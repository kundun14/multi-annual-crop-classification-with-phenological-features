
#INPUTS:
#bbox = dir / 'roi_cloud_analysis.shp' 
#BBOX = gpd.read_file(bbox) 
#CRS='EPSG:32718'
#DATES = ('2021-01-01' , '2021-12-31')



import ee
import geemap
import geopandas as gpd


ee.Authenticate()
ee.Initialize()

def export_s2_images(bbox_path, dates=('2021-01-01', '2021-12-31'), crs='EPSG:32718', scale=10):
    """
    Export Sentinel-2 images with cloud probability, SCL, shadow mask, and cloud score bands.
    
    Parameters
    ----------
    bbox_path : str or pathlib.Path
        Path to shapefile with AOI.
    dates : tuple (start_date, end_date)
        Date range for filtering Sentinel-2 images.
    crs : str
        Coordinate reference system for export (e.g., 'EPSG:32718').
    scale : int
        Pixel resolution in meters for export (default = 10).
    """

    # Load AOI
    bbox = gpd.read_file(bbox_path)[['geometry']]
    bbox_ee = geemap.gdf_to_ee(bbox)
    bbox_ee_bounds = bbox_ee.geometry().bounds()

    # Collections
    s2 = ee.ImageCollection("COPERNICUS/S2_SR")
    s2Clouds = ee.ImageCollection('COPERNICUS/S2_CLOUD_PROBABILITY')
    csPlus = ee.ImageCollection('GOOGLE/CLOUD_SCORE_PLUS/V1/S2_HARMONIZED')

    # Filter by AOI + Date
    date_filter = ee.Filter.And(
        ee.Filter.bounds(bbox_ee),
        ee.Filter.date(dates[0], dates[1])
    )
    s2Sr = s2.filter(date_filter)
    s2Clouds_filtered = s2Clouds.filter(date_filter)
    csPlus_filtered = csPlus.filter(date_filter)

    # Functions to add bands
    def add_cloud_prob_band(img):
        cloud_prob = ee.Image(
            s2Clouds_filtered.filter(
                ee.Filter.equals('system:index', img.get('system:index'))
            ).first()
        )
        cloud_prob_uint16 = cloud_prob.select('probability').uint16()
        return img.addBands(cloud_prob_uint16)

    def add_scl_band(img):
        scl = img.select('SCL')
        return img.addBands(scl.rename('SCL'))

    def add_shadow_band(img):
        scl = img.select('SCL')
        shadow_mask = scl.eq(3).rename('shadow_mask').uint16()
        return img.addBands(shadow_mask)

    def add_cs_band(img):
        cs_img = ee.Image(
            csPlus_filtered.filter(
                ee.Filter.equals('system:index', img.get('system:index'))
            ).first()
        )
        cs = cs_img.select('cs').multiply(10000).uint16().rename('cs')
        cs_cdf = cs_img.select('cs_cdf').multiply(10000).uint16().rename('cs_cdf')
        return img.addBands([cs, cs_cdf])

    # Build pipeline
    s2_with_cloud_probability = s2Sr.map(add_cloud_prob_band)
    s2_with_cloud_probability = s2_with_cloud_probability.filter(
        ee.Filter.lt('CLOUDY_PIXEL_PERCENTAGE', 100)
    )
    s2_with_cloud_probability = s2_with_cloud_probability.map(add_scl_band)
    s2_with_cloud_probability = s2_with_cloud_probability.map(add_shadow_band)
    s2_output = s2_with_cloud_probability.map(add_cs_band)

    # Select final bands
    s2_output = s2_output.select([
        'B2', 'B3', 'B4', 'B5', 'B6', 'B7', 'B8', 'B8A',
        'B11', 'B12', 'probability', 'shadow_mask', 'cs', 'cs_cdf'
    ])

    # Export images
    images = s2_output.toList(s2_output.size())
    for i in range(images.size().getInfo()):
        image = ee.Image(images.get(i))
        date = ee.Date(image.get('system:time_start')).format('YYYY-MM-dd').getInfo()
        image_name = f's2_{date}'

        print(f"Exporting {image_name}...")

        geemap.ee_export_image_to_drive(
            image,
            description=image_name,
            scale=scale,
            crs=crs,
            region=bbox_ee_bounds,
            maxPixels=1e13
        )
