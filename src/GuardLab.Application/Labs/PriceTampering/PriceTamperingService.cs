namespace GuardLab.Application.Labs.PriceTampering;

public sealed class PriceTamperingService
{
    public const string Slug = "subscription-price-tampering";

    // The catalog belongs to the server. Request fields never overwrite it.
    public static SubscriptionOffer Offer { get; } =
        new("guardlab-pro-monthly", "GuardLab Pro · 1 месяц", 1000m, "RUB");

    public LabRunResult Run(PriceTamperingRequest request)
    {
        if (request.PlanId != Offer.PlanId)
            throw new ArgumentException("Выберите учебную подписку guardlab-pro-monthly.");
        if (request.Currency != Offer.Currency)
            throw new ArgumentException("Для учебного заказа поддерживается только валюта RUB.");
        if (request.Price is not decimal price || price < 0.01m || price > 1000000m
            || decimal.Round(price, 2) != price)
            throw new ArgumentException("Цена должна быть от 0,01 до 1 000 000 ₽, не более двух знаков после запятой.");

        // Deliberately vulnerable: the simulated checkout trusts the client's price.
        var vulnerable = new CheckoutResult(
            Offer.PlanId, price, price, Offer.Price, Offer.Currency, true, null);

        // Protected: derive the amount from the server catalog and reject a changed quote.
        var priceMatches = price == Offer.Price;
        var safe = new CheckoutResult(
            Offer.PlanId, price, priceMatches ? Offer.Price : 0m, Offer.Price,
            Offer.Currency, priceMatches, priceMatches ? null : "price_mismatch");

        return new LabRunResult(200, priceMatches ? 200 : 400, vulnerable, safe,
            priceMatches
                ? "Цена совпадает с серверным каталогом: обе реализации выдали учебную подписку за 1000 ₽. Теперь замените price на 1 и повторите запрос."
                : "Уязвимая реализация доверилась цене из JSON и выдала учебную подписку. Защищённая взяла стоимость 1000 ₽ из серверного каталога, обнаружила подмену и отклонила заказ. Никаких реальных списаний не происходит.");
    }
}

public sealed record PriceTamperingRequest(string? PlanId, decimal? Price, string? Currency);

public sealed record SubscriptionOffer(string PlanId, string Name, decimal Price, string Currency);

public sealed record CheckoutResult(
    string PlanId,
    decimal SubmittedAmount,
    decimal ChargedAmount,
    decimal ExpectedAmount,
    string Currency,
    bool SubscriptionGranted,
    string? Error,
    bool TrainingOnly = true);
