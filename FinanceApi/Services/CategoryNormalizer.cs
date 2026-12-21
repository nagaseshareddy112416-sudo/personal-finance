using System;

namespace FinanceApi.Services;

public static class CategoryNormalizer
{
    // Official 12 Categories
    public const string FriendsAndFamily = "Friends & Family";
    public const string GroceriesAndDailyNeeds = "Groceries & Daily Needs";
    public const string FoodAndRestaurants = "Food & Restaurants";
    public const string EntertainmentAndGames = "Entertainment & Games";
    public const string Shopping = "Shopping";
    public const string TransportAndTravel = "Transport & Travel";
    public const string BillsAndUtilities = "Bills & Utilities";
    public const string HealthAndPersonalCare = "Health & Personal Care";
    public const string RentAndAccommodation = "Rent & Accommodation";
    public const string EducationAndLearning = "Education & Learning";
    public const string Loans = "Loans";
    public const string OtherExpenses = "Other Expenses";

    public static string Normalize(string? category)
    {
        if (string.IsNullOrWhiteSpace(category))
            return OtherExpenses;

        var c = category.Trim();

        // Exact official category matches
        if (c.Equals(FriendsAndFamily, StringComparison.OrdinalIgnoreCase)) return FriendsAndFamily;
        if (c.Equals(GroceriesAndDailyNeeds, StringComparison.OrdinalIgnoreCase)) return GroceriesAndDailyNeeds;
        if (c.Equals(FoodAndRestaurants, StringComparison.OrdinalIgnoreCase)) return FoodAndRestaurants;
        if (c.Equals(EntertainmentAndGames, StringComparison.OrdinalIgnoreCase)) return EntertainmentAndGames;
        if (c.Equals(Shopping, StringComparison.OrdinalIgnoreCase)) return Shopping;
        if (c.Equals(TransportAndTravel, StringComparison.OrdinalIgnoreCase)) return TransportAndTravel;
        if (c.Equals(BillsAndUtilities, StringComparison.OrdinalIgnoreCase)) return BillsAndUtilities;
        if (c.Equals(HealthAndPersonalCare, StringComparison.OrdinalIgnoreCase)) return HealthAndPersonalCare;
        if (c.Equals(RentAndAccommodation, StringComparison.OrdinalIgnoreCase)) return RentAndAccommodation;
        if (c.Equals(EducationAndLearning, StringComparison.OrdinalIgnoreCase)) return EducationAndLearning;
        if (c.Equals(Loans, StringComparison.OrdinalIgnoreCase)) return Loans;
        if (c.Equals(OtherExpenses, StringComparison.OrdinalIgnoreCase)) return OtherExpenses;
        if (c.Equals("Overall", StringComparison.OrdinalIgnoreCase)) return "Overall";

        // Aliases / Sub-categories / Legacy mappings
        if (c.Contains("Friend", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Family", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Relative", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Transfer", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Personal", StringComparison.OrdinalIgnoreCase))
            return FriendsAndFamily;

        if (c.Contains("Grocer", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Daily Need", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("DMart", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Supermarket", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Blinkit", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Zepto", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Instamart", StringComparison.OrdinalIgnoreCase))
            return GroceriesAndDailyNeeds;

        if (c.Contains("Food", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Dining", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Restaurant", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Swiggy", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Zomato", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Cafe", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Bakery", StringComparison.OrdinalIgnoreCase))
            return FoodAndRestaurants;

        if (c.Contains("Entertain", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Digital", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Game", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Movie", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Cinema", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Netflix", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Prime", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Hotstar", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Spotify", StringComparison.OrdinalIgnoreCase))
            return EntertainmentAndGames;

        if (c.Contains("Shop", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Cloth", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Mall", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Amazon", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Flipkart", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Myntra", StringComparison.OrdinalIgnoreCase))
            return Shopping;

        if (c.Contains("Transport", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Travel", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Fuel", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Petrol", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Diesel", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Cab", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Uber", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Ola", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Rapido", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Metro", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Train", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("IRCTC", StringComparison.OrdinalIgnoreCase))
            return TransportAndTravel;

        if (c.Contains("Bill", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Utilit", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Recharge", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Electric", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Water", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Gas", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Broadband", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Wifi", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Jio", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Airtel", StringComparison.OrdinalIgnoreCase))
            return BillsAndUtilities;

        if (c.Contains("Health", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Medic", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Care", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Groom", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Pharmacy", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Hospital", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Clinic", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Doctor", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Apollo", StringComparison.OrdinalIgnoreCase))
            return HealthAndPersonalCare;

        if (c.Contains("Rent", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Accommodat", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("PG", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Hostel", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Flat", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Maintenance", StringComparison.OrdinalIgnoreCase))
            return RentAndAccommodation;

        if (c.Contains("Educat", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Learn", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Coaching", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("AICCC", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("School", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("College", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Tuition", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Course", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Book", StringComparison.OrdinalIgnoreCase))
            return EducationAndLearning;

        if (c.Contains("Loan", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("EMI", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Kredit", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Debt", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Interest", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Bajaj", StringComparison.OrdinalIgnoreCase) ||
            c.Contains("Finance", StringComparison.OrdinalIgnoreCase))
            return Loans;

        return OtherExpenses;
    }
}
