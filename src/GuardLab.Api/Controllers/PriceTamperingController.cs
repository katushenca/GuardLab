using GuardLab.Api.Metrics;
using GuardLab.Application.Labs;
using GuardLab.Application.Labs.PriceTampering;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace GuardLab.Api.Controllers;

[ApiController]
public sealed class PriceTamperingController(
    LabCatalogService catalog,
    LabAdminService admin,
    PriceTamperingService scenario,
    ILogger<PriceTamperingController> logger) : ControllerBase
{
    private string MetricSource => string.Equals(Request.Headers["X-GuardLab-Probe"], "synthetic",
        StringComparison.OrdinalIgnoreCase) ? "synthetic" : "user";

    [HttpGet("api/labs/" + PriceTamperingService.Slug + "/offer")]
    public async Task<IActionResult> Offer(CancellationToken cancellationToken)
    {
        var lab = await catalog.GetBySlugAsync(PriceTamperingService.Slug, cancellationToken);
        return lab is null ? NotFound() : Ok(PriceTamperingService.Offer);
    }

    [HttpPost("api/labs/" + PriceTamperingService.Slug + "/run")]
    public async Task<IActionResult> Run([FromBody] PriceTamperingRequest request,
        CancellationToken cancellationToken)
    {
        var lab = await catalog.GetBySlugAsync(PriceTamperingService.Slug, cancellationToken);
        return lab is null ? NotFound() : Compare(lab.Id, request);
    }

    [Authorize(Roles = "admin")]
    [HttpGet("api/admin/labs/{id:guid}/price-tampering/offer")]
    public async Task<IActionResult> PreviewOffer(Guid id, CancellationToken cancellationToken)
    {
        var lab = await admin.GetByIdAsync(id, cancellationToken);
        if (lab is null) return NotFound();
        if (lab.Slug != PriceTamperingService.Slug) return WrongScenario();
        return Ok(PriceTamperingService.Offer);
    }

    [Authorize(Roles = "admin")]
    [HttpPost("api/admin/labs/{id:guid}/price-tampering/run")]
    public async Task<IActionResult> Preview(Guid id, [FromBody] PriceTamperingRequest request,
        CancellationToken cancellationToken)
    {
        var lab = await admin.GetByIdAsync(id, cancellationToken);
        if (lab is null) return NotFound();
        if (lab.Slug != PriceTamperingService.Slug) return WrongScenario();
        return Compare(id, request);
    }

    private IActionResult Compare(Guid labId, PriceTamperingRequest request)
    {
        try
        {
            var result = scenario.Run(request);
            GuardLabMetrics.RecordLabRun("success", MetricSource);
            logger.LogInformation(
                "Application event {EventName} outcome {Outcome} labId {LabId} vulnerableStatusCode {VulnerableStatusCode} safeStatusCode {SafeStatusCode}",
                "lab.run", "completed", labId, result.VulnerableStatusCode, result.SafeStatusCode);
            return Ok(result);
        }
        catch (ArgumentException ex)
        {
            GuardLabMetrics.RecordLabRun("rejected", MetricSource);
            logger.LogWarning("Application event {EventName} outcome {Outcome} labId {LabId} reason {Reason}",
                "lab.run", "rejected", labId, "invalid_training_input");
            return BadRequest(new { error = "invalid_training_input", message = ex.Message });
        }
    }

    private ConflictObjectResult WrongScenario() => Conflict(new
    {
        error = "scenario_not_implemented",
        message = "Этот обработчик предназначен для лаборатории с подменой цены."
    });
}
