using AlzheimerApp.Domain.Enums;

namespace AlzheimerApp.Application.DTOs.MemoryContents;

public class MemoryContentResponse
{
    public Guid Id { get; set; }
    public Guid PatientId { get; set; }
    public MemoryContentType ContentType { get; set; }
    /// <summary>Null when no title was given.</summary>
    public string? Title { get; set; }
    public string? Description { get; set; }
    public string? FileUrl { get; set; }
    public string? PersonName { get; set; }
    public string? Relationship { get; set; }
    public bool IsActive { get; set; }
    public DateTime CreatedAt { get; set; }

    // Uploader (care team member who added the memory) — for the feed post header.
    public Guid UploaderId { get; set; }
    public string? UploaderName { get; set; }
    public string? UploaderProfilePhotoUrl { get; set; }
}