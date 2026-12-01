namespace AlzheimerApp.Application.DTOs.Medicines;

/// <summary>One daily time of a medicine and the dose taken at that time.</summary>
public class MedicineScheduleItem
{
    /// <summary>Local (Turkey) time of day, e.g. "14:00:00".</summary>
    public TimeSpan Time { get; set; }

    /// <summary>
    /// Dose at this time, e.g. "2 Hap". In requests: optional, empty = the medicine's default <c>dosage</c>.
    /// In responses: always filled (the default is filled in).
    /// </summary>
    public string? Dosage { get; set; }
}