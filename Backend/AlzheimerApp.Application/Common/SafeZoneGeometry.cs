using AlzheimerApp.Domain.Entities;
using AlzheimerApp.Domain.Enums;

namespace AlzheimerApp.Application.Common;

/// <summary>Is a position inside the patient's safe zones? One rule for alerts, dashboards and the map.</summary>
public static class SafeZoneGeometry
{
    /// <summary>
    /// GPS accuracy (up to this many meters) is given to the patient as benefit of the doubt, so a patient
    /// standing near the edge is not reported "outside" because of GPS jitter.
    /// </summary>
    public const double MaxAccuracyBufferMeters = 50;

    public static SafeZoneStatus StatusOf(double latitude, double longitude, IReadOnlyCollection<SafeZone> activeZones, double accuracyMeters = 0)
    {
        if (activeZones.Count == 0) return SafeZoneStatus.NoSafeZone;
        return ContainingZone(latitude, longitude, activeZones, accuracyMeters) != null
            ? SafeZoneStatus.Inside
            : SafeZoneStatus.Outside;
    }

    /// <summary>The first active zone that contains the position, or null.</summary>
    public static SafeZone? ContainingZone(double latitude, double longitude, IEnumerable<SafeZone> activeZones, double accuracyMeters = 0)
    {
        var buffer = Math.Clamp(accuracyMeters, 0, MaxAccuracyBufferMeters);
        return activeZones.FirstOrDefault(z =>
            DistanceMeters(latitude, longitude, z.CenterLat, z.CenterLng) <= z.RadiusMeters + buffer);
    }

    /// <summary>Great-circle distance in meters (Haversine).</summary>
    public static double DistanceMeters(double lat1, double lon1, double lat2, double lon2)
    {
        const double earthRadius = 6371e3;
        var phi1 = lat1 * Math.PI / 180;
        var phi2 = lat2 * Math.PI / 180;
        var deltaPhi = (lat2 - lat1) * Math.PI / 180;
        var deltaLambda = (lon2 - lon1) * Math.PI / 180;

        var a = Math.Sin(deltaPhi / 2) * Math.Sin(deltaPhi / 2) +
                Math.Cos(phi1) * Math.Cos(phi2) *
                Math.Sin(deltaLambda / 2) * Math.Sin(deltaLambda / 2);
        return earthRadius * 2 * Math.Atan2(Math.Sqrt(a), Math.Sqrt(1 - a));
    }
}