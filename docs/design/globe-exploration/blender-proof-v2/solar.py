"""Meridian SunPosition J2000 approximation, with explicit Blender axis conversion."""
import math
from datetime import datetime
def sun_direction(iso):
    date=datetime.fromisoformat(iso.replace('Z','+00:00'))
    assert date.tzinfo is not None
    d=date.timestamp()/86400+2440587.5-2451545
    rad=math.pi/180
    mean=(280.460+.9856474*d)%360
    anomaly=((357.528+.9856003*d)%360)*rad
    ecliptic=(mean+1.915*math.sin(anomaly)+.020*math.sin(2*anomaly))*rad
    obliquity=(23.439-.0000004*d)*rad
    ra=math.atan2(math.cos(obliquity)*math.sin(ecliptic),math.cos(ecliptic))
    dec=math.asin(math.sin(obliquity)*math.sin(ecliptic))
    centuries=d/36525
    sidereal=(280.46061837+360.98564736629*d+.000387933*centuries**2-centuries**3/38710000)%360
    longitude=ra-sidereal*rad
    return (math.cos(dec)*math.sin(longitude),math.sin(dec),math.cos(dec)*math.cos(longitude))
def blender_sun_direction(iso):
    x,y,z=sun_direction(iso)
    return x,-z,y
def apply_solar_time(scene,iso):
    import bpy
    from mathutils import Vector
    sun=bpy.data.objects['Preview Sun — move to change time of day']
    sun.location=Vector(blender_sun_direction(iso))*5
    scene['review_instant_utc']=iso
    scene['native_sun_direction']=list(sun_direction(iso))
    scene['lighting']='Meridian SunPosition at review_instant_utc; softbox disabled; minimal ambient fill'
