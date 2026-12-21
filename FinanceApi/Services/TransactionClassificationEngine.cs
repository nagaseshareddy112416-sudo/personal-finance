using System.Text.RegularExpressions;
using FinanceApi.Models;

namespace FinanceApi.Services;

public class TransactionClassificationEngine : ITransactionClassificationEngine
{
    // Level 1: Known Merchant Directory (Merchant Pattern -> (Category, CleanName, OptionalType))
    private static readonly Dictionary<string, (string Category, string CleanName, string? OverrideType)> KnownMerchants = new(StringComparer.OrdinalIgnoreCase)
    {
        // 1. Food & Restaurants
        { "SWIGGY", ("Food & Restaurants", "Swiggy", "Expense") },
        { "ZOMATO", ("Food & Restaurants", "Zomato", "Expense") },
        { "DOMINOS", ("Food & Restaurants", "Domino's Pizza", "Expense") },
        { "MCDONALDS", ("Food & Restaurants", "McDonald's", "Expense") },
        { "BURGER KING", ("Food & Restaurants", "Burger King", "Expense") },
        { "KFC", ("Food & Restaurants", "KFC", "Expense") },
        { "STARBUCKS", ("Food & Restaurants", "Starbucks", "Expense") },
        { "SUBWAY", ("Food & Restaurants", "Subway", "Expense") },
        { "PIZZA HUT", ("Food & Restaurants", "Pizza Hut", "Expense") },
        { "CHAI POINT", ("Food & Restaurants", "Chai Point", "Expense") },
        { "CHAAYOS", ("Food & Restaurants", "Chaayos", "Expense") },
        { "HALDIRAM", ("Food & Restaurants", "Haldiram's", "Expense") },
        { "CREAM STONE", ("Food & Restaurants", "Cream Stone Ice Cream", "Expense") },

        // 2. Groceries & Daily Needs (DMart, Blinkit, Zepto, Kirana, Milk, Fruits, Vegetables)
        { "DMART", ("Groceries & Daily Needs", "DMart Supermarket", "Expense") },
        { "D-MART", ("Groceries & Daily Needs", "DMart Supermarket", "Expense") },
        { "AVENUE", ("Groceries & Daily Needs", "DMart Supermarket", "Expense") },
        { "BLINKIT", ("Groceries & Daily Needs", "Blinkit", "Expense") },
        { "ZEPTO", ("Groceries & Daily Needs", "Zepto", "Expense") },
        { "INSTAMART", ("Groceries & Daily Needs", "Swiggy Instamart", "Expense") },
        { "BIGBASKET", ("Groceries & Daily Needs", "BigBasket", "Expense") },
        { "RELIANCE SMART", ("Groceries & Daily Needs", "Reliance Smart", "Expense") },
        { "RELIANCE FRESH", ("Groceries & Daily Needs", "Reliance Fresh", "Expense") },
        { "SMART BAZAAR", ("Groceries & Daily Needs", "Smart Bazaar", "Expense") },
        { "MORE RETAIL", ("Groceries & Daily Needs", "More Supermarket", "Expense") },
        { "NATURES BASKET", ("Groceries & Daily Needs", "Nature's Basket", "Expense") },
        { "SPENCERS", ("Groceries & Daily Needs", "Spencer's Retail", "Expense") },

        // 3. Shopping (Clothing, Electronics, Online Shopping)
        { "AMAZON", ("Shopping", "Amazon India", "Expense") },
        { "FLIPKART", ("Shopping", "Flipkart", "Expense") },
        { "MYNTRA", ("Shopping", "Myntra", "Expense") },
        { "AJIO", ("Shopping", "Ajio Fashion", "Expense") },
        { "NYKAA", ("Shopping", "Nykaa", "Expense") },
        { "MEESHO", ("Shopping", "Meesho", "Expense") },
        { "ZARA", ("Shopping", "Zara", "Expense") },
        { "H&M", ("Shopping", "H&M", "Expense") },
        { "DECATHLON", ("Shopping", "Decathlon Sports", "Expense") },
        { "CROMA", ("Shopping", "Croma Electronics", "Expense") },
        { "RELIANCE DIGITAL", ("Shopping", "Reliance Digital", "Expense") },
        { "CMR", ("Shopping", "CMR Shopping Mall", "Expense") },

        // 4. Transport & Travel (Petrol, Diesel, Cabs, Trains, Flights, FASTag)
        { "INDIAN OIL", ("Transport & Travel", "Indian Oil Fuel", "Expense") },
        { "IOCL", ("Transport & Travel", "Indian Oil Fuel", "Expense") },
        { "HPCL", ("Transport & Travel", "HP Petrol Pump", "Expense") },
        { "BPCL", ("Transport & Travel", "Bharat Petroleum", "Expense") },
        { "SHELL", ("Transport & Travel", "Shell Fuel Station", "Expense") },
        { "PETROL", ("Transport & Travel", "Petrol Pump", "Expense") },
        { "DIESEL", ("Transport & Travel", "Diesel Station", "Expense") },
        { "UBER", ("Transport & Travel", "Uber", "Expense") },
        { "OLA", ("Transport & Travel", "Ola Cabs", "Expense") },
        { "RAPIDO", ("Transport & Travel", "Rapido", "Expense") },
        { "IRCTC", ("Transport & Travel", "IRCTC Railways", "Expense") },
        { "IXIGO", ("Transport & Travel", "Ixigo Travel", "Expense") },
        { "TICKETSIMPLY", ("Transport & Travel", "TicketSimply", "Expense") },
        { "CONFIRMTKT", ("Transport & Travel", "ConfirmTkt", "Expense") },
        { "MAKEMYTRIP", ("Transport & Travel", "MakeMyTrip", "Expense") },
        { "YATRA", ("Transport & Travel", "Yatra", "Expense") },
        { "REDBUS", ("Transport & Travel", "RedBus", "Expense") },
        { "ABHIBUS", ("Transport & Travel", "AbhiBus", "Expense") },
        { "INDIGO", ("Transport & Travel", "IndiGo Airlines", "Expense") },
        { "AIR INDIA", ("Transport & Travel", "Air India", "Expense") },
        { "FASTAG", ("Transport & Travel", "Toll FASTag", "Expense") },
        { "METRO", ("Transport & Travel", "City Metro Transit", "Expense") },

        // 5. Rent & Accommodation
        { "NOBROKER", ("Rent & Accommodation", "NoBroker Rent", "Expense") },
        { "MAGICBRICKS", ("Rent & Accommodation", "Magicbricks Rent", "Expense") },

        // 6. Bills & Utilities
        { "BESCOM", ("Bills & Utilities", "BESCOM Electricity", "Expense") },
        { "TNEB", ("Bills & Utilities", "TNEB Electricity", "Expense") },
        { "TATA POWER", ("Bills & Utilities", "Tata Power", "Expense") },
        { "ADANI ELECTRICITY", ("Bills & Utilities", "Adani Electricity", "Expense") },
        { "MAHADISCOM", ("Bills & Utilities", "MSEDCL Electricity", "Expense") },
        { "BWSSB", ("Bills & Utilities", "Water Board", "Expense") },
        { "AIRTEL", ("Bills & Utilities", "Airtel Broadband/Recharge", "Expense") },
        { "JIO", ("Bills & Utilities", "Jio Telecom/Fiber", "Expense") },
        { "ACT FIBERNET", ("Bills & Utilities", "ACT Fibernet", "Expense") },
        { "HATHWAY", ("Bills & Utilities", "Hathway Broadband", "Expense") },
        { "BILLDESK", ("Bills & Utilities", "BillDesk Utility", "Expense") },
        { "BBPS", ("Bills & Utilities", "Bharat BillPay", "Expense") },
        { "CRED", ("Bills & Utilities", "CRED Card Repayment", "Expense") },
        { "LIC", ("Bills & Utilities", "LIC Life Insurance", "Expense") },
        { "HDFC LIFE", ("Bills & Utilities", "HDFC Life Insurance", "Expense") },
        { "ICICI PRU", ("Bills & Utilities", "ICICI Prudential", "Expense") },

        // 7. Entertainment & Games
        { "NETFLIX", ("Entertainment & Games", "Netflix Subscription", "Expense") },
        { "SPOTIFY", ("Entertainment & Games", "Spotify Music", "Expense") },
        { "PRIME VIDEO", ("Entertainment & Games", "Amazon Prime", "Expense") },
        { "HOTSTAR", ("Entertainment & Games", "Disney+ Hotstar", "Expense") },
        { "BOOKMYSHOW", ("Entertainment & Games", "BookMyShow", "Expense") },
        { "PVR", ("Entertainment & Games", "PVR Cinemas", "Expense") },
        { "INOX", ("Entertainment & Games", "INOX Leisure", "Expense") },
        { "YOUTUBE", ("Entertainment & Games", "YouTube Premium", "Expense") },
        { "APPLE.COM", ("Entertainment & Games", "Apple Services", "Expense") },
        { "GOOGLE PLAY", ("Entertainment & Games", "Google Play Store", "Expense") },
        { "GOOGLE", ("Entertainment & Games", "Google Services", "Expense") },

        // 8. Health & Personal Care
        { "APOLLO", ("Health & Personal Care", "Apollo Pharmacy/Hospital", "Expense") },
        { "NETMEDS", ("Health & Personal Care", "Netmeds", "Expense") },
        { "PHARMEASY", ("Health & Personal Care", "PharmEasy", "Expense") },
        { "1MG", ("Health & Personal Care", "Tata 1mg", "Expense") },
        { "PRACTO", ("Health & Personal Care", "Practo Health", "Expense") },
        { "MEDPLUS", ("Health & Personal Care", "MedPlus Pharmacy", "Expense") },
        { "NATURALS", ("Health & Personal Care", "Naturals Salon", "Expense") },

        // 9. Education & Learning
        { "UDEMY", ("Education & Learning", "Udemy Online Courses", "Expense") },
        { "COURSERA", ("Education & Learning", "Coursera", "Expense") },
        { "UNACADEMY", ("Education & Learning", "Unacademy", "Expense") },
        { "BYJUS", ("Education & Learning", "Byju's Learning", "Expense") },
        { "SIMPLILEARN", ("Education & Learning", "Simplilearn", "Expense") },

        // 10. Loans & Loan Repayments (Tracked under Loans category)
        { "KREDITBEE", ("Loans", "Kreditbee Loan", "Loan Payment") },
        { "KBYESB", ("Loans", "Kreditbee Loan", "Loan Payment") },
        { "MONEYVIEW", ("Loans", "MoneyView Loan", "Loan Payment") },
        { "CASHE", ("Loans", "CASHe Loan", "Loan Payment") },
        { "KISHT", ("Loans", "Kissht Loan", "Loan Payment") },
        { "FIBE", ("Loans", "Fibe Loan", "Loan Payment") },
        { "EARLYSALARY", ("Loans", "EarlySalary / Fibe", "Loan Payment") },
        { "NAVI", ("Loans", "Navi Loan", "Loan Payment") },
        { "BAJAJ FINANCE", ("Loans", "Bajaj Finance EMI", "Loan Payment") },
        { "MUTHOOT", ("Loans", "Muthoot Finance", "Loan Payment") },
        { "MANAPPURAM", ("Loans", "Manappuram Finance", "Loan Payment") },
        { "CHOLA", ("Loans", "Cholamandalam Finance", "Loan Payment") },
        { "HOME CREDIT", ("Loans", "Home Credit EMI", "Loan Payment") },
        { "TATA CAPITAL", ("Loans", "Tata Capital EMI", "Loan Payment") },
        { "ZERODHA", ("Other Expenses", "Zerodha Broking", "Investment") },
        { "GROWW", ("Other Expenses", "Groww Investments", "Investment") },
        { "ANGEL ONE", ("Other Expenses", "Angel One", "Investment") },
        { "UPSTOX", ("Other Expenses", "Upstox", "Investment") },
        { "KFINTECH", ("Other Expenses", "KFin Technologies Mutual Fund", "Investment") },
        { "CAMS", ("Other Expenses", "CAMS Mutual Fund", "Investment") },
    };

    public CategorizationResult ClassifyAndCategorize(
        string rawDescription, 
        decimal debit, 
        decimal credit, 
        string? refNumber, 
        IEnumerable<UserMerchantRule>? userRules)
    {
        var desc = (rawDescription ?? string.Empty).Trim();
        var upperDesc = desc.ToUpperInvariant();
        var isCredit = credit > 0 && debit <= 0;

        var result = new CategorizationResult
        {
            TransactionType = isCredit ? "Income" : "Expense",
            Category = isCredit ? "Salary" : "Other",
            PaymentMethod = DetectPaymentMethod(upperDesc),
            UpiOrUtr = ExtractUpiOrUtr(desc, refNumber)
        };

        // --- High Priority Checks for Credits: Refund, Reversal, Cashback ---
        if (isCredit && (upperDesc.Contains("REFUND") || upperDesc.Contains("REVERSAL") || 
                         upperDesc.Contains("CASHBACK") || upperDesc.Contains("REV:") || 
                         upperDesc.Contains("RETURN") || upperDesc.Contains("FAILED TXN") ||
                         upperDesc.Contains("REV-") || upperDesc.Contains("REV.")))
        {
            result.TransactionType = "Refund";
            result.Category = "Refund";
            result.CleanMerchant = ExtractMerchantFromUpi(desc) ?? "Merchant Refund";
            result.ConfidenceScore = 0.95;
            result.Source = "KeywordMatch";
            result.ReviewStatus = "HighConfidence";
            return result;
        }

        // --- Failed / Reversed Debits -> Treat as Reversal / Refund ---
        if (!isCredit && (upperDesc.Contains("FAILED") || upperDesc.Contains("DECLINED") || 
                          upperDesc.Contains("REVERSED") || upperDesc.Contains("TXN REVERSAL")))
        {
            result.TransactionType = "Refund";
            result.Category = "Refund";
            result.CleanMerchant = ExtractMerchantFromUpi(desc) ?? "Reversed Transaction";
            result.ConfidenceScore = 0.95;
            result.Source = "KeywordMatch";
            result.ReviewStatus = "HighConfidence";
            return result;
        }

        // --- High Priority Salary / Payroll Credits ---
        if (isCredit && (upperDesc.Contains("SALARY") || upperDesc.Contains("PAYROLL") || 
                         upperDesc.Contains("SAL CR") || upperDesc.Contains("STIPEND") ||
                         upperDesc.Contains("WAGES") || upperDesc.Contains("BONUS")))
        {
            result.TransactionType = "Income";
            result.Category = "Salary";
            result.CleanMerchant = ExtractPayerName(desc, "Salary / Employer");
            result.ConfidenceScore = 0.96;
            result.Source = "KeywordMatch";
            result.ReviewStatus = "HighConfidence";
            return result;
        }

        // --- Loans Received Credits (Do NOT treat as salary or ordinary income!) ---
        if (isCredit && (upperDesc.Contains("DISBURSE") || upperDesc.Contains("LOAN PROCEED") || 
                         upperDesc.Contains("SANCTION") || upperDesc.Contains("KREDITBEE") ||
                         upperDesc.Contains("MONEYVIEW") || upperDesc.Contains("EARLYSALARY") ||
                         upperDesc.Contains("NAVI LOAN") || upperDesc.Contains("BAJAJ FINANCE")))
        {
            result.TransactionType = "Loan Received";
            result.Category = "Loans";
            result.SubCategory = "Personal Loan Payment";
            result.CleanMerchant = ExtractMerchantFromUpi(desc) ?? "Loan Received";
            result.ConfidenceScore = 0.95;
            result.Source = "KeywordMatch";
            result.ReviewStatus = "HighConfidence";
            return result;
        }

        // --- Loan Repayment Received from friends/borrowers (Do NOT count as ordinary income!) ---
        if (isCredit && (upperDesc.Contains("LOAN RETURN") || upperDesc.Contains("LOAN REPAID") || 
                         upperDesc.Contains("DEBT RECOVER") || upperDesc.Contains("HAND LOAN RET")))
        {
            result.TransactionType = "Loan Repayment Received";
            result.Category = "Loans";
            result.SubCategory = "Loan Repayment Received";
            result.CleanMerchant = ExtractMerchantFromUpi(desc) ?? "Loan Repayment Received";
            result.ConfidenceScore = 0.95;
            result.Source = "KeywordMatch";
            result.ReviewStatus = "HighConfidence";
            return result;
        }

        // --- Level 0: User Custom Rules (Personal Merchant Memory) ---
        if (userRules != null)
        {
            foreach (var rule in userRules.Where(r => r.IsActive))
            {
                var pat = rule.MerchantPattern.ToUpperInvariant();
                bool matches = rule.MatchType switch
                {
                    "Exact" => upperDesc.Equals(pat, StringComparison.OrdinalIgnoreCase),
                    "StartsWith" => upperDesc.StartsWith(pat, StringComparison.OrdinalIgnoreCase),
                    _ => upperDesc.Contains(pat, StringComparison.OrdinalIgnoreCase)
                };

                if (matches)
                {
                    // Direction guard: A Debit (Withdrawal) cannot be flipped to Income by a rule, and a Credit cannot be flipped to Expense
                    if (!isCredit && rule.AssignedType.Equals("Income", StringComparison.OrdinalIgnoreCase))
                    {
                        continue;
                    }
                    if (isCredit && rule.AssignedType.Equals("Expense", StringComparison.OrdinalIgnoreCase))
                    {
                        continue;
                    }

                    result.Category = CategoryNormalizer.Normalize(rule.AssignedCategory);
                    result.TransactionType = rule.AssignedType;
                    result.CleanMerchant = CleanMerchantName(rule.MerchantPattern);
                    result.ConfidenceScore = 0.98;
                    result.Source = "UserRule";
                    result.ReviewStatus = "HighConfidence";
                    return result;
                }
            }
        }

        // --- Level 1: Known Merchant Matching ---
        foreach (var kvp in KnownMerchants)
        {
            bool matches = kvp.Key.Length <= 4
                ? Regex.IsMatch(upperDesc, $@"\b{Regex.Escape(kvp.Key)}\b")
                : upperDesc.Contains(kvp.Key);

            if (matches)
            {
                result.Category = kvp.Value.Category;
                result.CleanMerchant = kvp.Value.CleanName;
                if (!string.IsNullOrEmpty(kvp.Value.OverrideType))
                {
                    result.TransactionType = kvp.Value.OverrideType;
                }
                result.ConfidenceScore = 0.95;
                result.Source = "MerchantMatch";
                result.ReviewStatus = "HighConfidence";
                return result;
            }
        }

        // --- Level 2: Indian Banking Keyword & Narration Rules ---

        // A. Interest / Dividend Credits
        if (isCredit && (upperDesc.Contains("INT.PD") || upperDesc.Contains("INTEREST CREDITED") || 
                         upperDesc.Contains("DIVIDEND") || upperDesc.Contains("FD INT") ||
                         upperDesc.Contains("CREDIT INTEREST") || upperDesc.Contains("SAVINGS INT")))
        {
            result.TransactionType = "Income";
            result.Category = "Salary";
            result.CleanMerchant = "Bank Interest / Dividend";
            result.ConfidenceScore = 0.94;
            result.Source = "KeywordMatch";
            result.ReviewStatus = "HighConfidence";
            return result;
        }

        // B. Internal Transfers / Inter-Account Transfers (Must not be counted as expense)
        if (upperDesc.Contains("OWN A/C") || upperDesc.Contains("SELF TRANSFER") || 
            upperDesc.Contains("TO SELF") || upperDesc.Contains("FUNDS TRF TO") || 
            upperDesc.Contains("SWEEP TRF") || upperDesc.Contains("AUTO SWEEP") ||
            upperDesc.Contains("INTERNAL TRF") || upperDesc.Contains("TRANSFER TO OWN") ||
            upperDesc.Contains("TRANSFER FROM OWN") || upperDesc.Contains("TRANSFER TO X") ||
            Regex.IsMatch(upperDesc, @"TRANSFER TO (?:X+|\d{4,})"))
        {
            result.TransactionType = "Internal Transfer";
            result.Category = "Internal Transfer";
            result.CleanMerchant = "Self Account Transfer";
            result.ConfidenceScore = 0.98;
            result.Source = "KeywordMatch";
            result.ReviewStatus = "HighConfidence";
            return result;
        }

        // C. ATM Cash Withdrawals
        if (!isCredit && (upperDesc.Contains("ATM WDL") || upperDesc.Contains("CASH WDL") || 
                          upperDesc.Contains("ATM CASH") || upperDesc.Contains("NFS*") || 
                          upperDesc.Contains("CASH WITHDRAWAL") || upperDesc.Contains("ATM-WDL") ||
                          upperDesc.Contains("ATM DEBIT")))
        {
            result.TransactionType = "Cash Withdrawal";
            result.Category = "Other";
            result.CleanMerchant = "ATM Cash Withdrawal";
            result.PaymentMethod = "ATM";
            result.ConfidenceScore = 0.96;
            result.Source = "KeywordMatch";
            result.ReviewStatus = "HighConfidence";
            return result;
        }

        // D. Cash Deposit
        if (isCredit && (upperDesc.Contains("CDM") || upperDesc.Contains("CASH DEP") || 
                         upperDesc.Contains("BY CASH") || upperDesc.Contains("CASH DEPOSIT") ||
                         upperDesc.Contains("CDM DEPOSIT")))
        {
            result.TransactionType = "Cash Deposit";
            result.Category = "Other";
            result.CleanMerchant = "Cash Deposit at Branch/CDM";
            result.PaymentMethod = "Cash";
            result.ConfidenceScore = 0.94;
            result.Source = "KeywordMatch";
            result.ReviewStatus = "HighConfidence";
            return result;
        }

        // E. Bills & Utilities
        if (!isCredit && (upperDesc.Contains("ELECTRICITY") || upperDesc.Contains("POWER") || 
                          upperDesc.Contains("BILL DESK") || upperDesc.Contains("BBPS") || 
                          upperDesc.Contains("BHARAT CONNECT") || upperDesc.Contains("RECHARGE") || 
                          upperDesc.Contains("GAS") || upperDesc.Contains("CYLINDER") || 
                          upperDesc.Contains("WATER BILL") || upperDesc.Contains("BROADBAND") || 
                          upperDesc.Contains("AIRTEL") || upperDesc.Contains("JIO") || 
                          upperDesc.Contains("BESCOM") || upperDesc.Contains("TNEB") || 
                          upperDesc.Contains("TSSPDCL") || upperDesc.Contains("APSPDCL") ||
                          upperDesc.Contains("APEPDCL") || upperDesc.Contains("WIFI") ||
                          upperDesc.Contains("ACT FIBERNET") || upperDesc.Contains("TATA PLAY") ||
                          upperDesc.Contains("INSURANCE") || upperDesc.Contains("PREMIUM") ||
                          upperDesc.Contains("LIC ")))
        {
            result.TransactionType = "Expense";
            result.Category = "Bills & Utilities";
            result.CleanMerchant = ExtractMerchantFromUpi(desc) ?? "Bills & Utilities";
            result.ConfidenceScore = 0.95;
            result.Source = "KeywordMatch";
            result.ReviewStatus = "HighConfidence";
            return result;
        }

        // F. Education / Coaching (AICCC)
        if (!isCredit && (upperDesc.Contains("AICCC") || upperDesc.Contains("COACHING") || 
                          upperDesc.Contains("TUITION") || upperDesc.Contains("COLLEGE") || 
                          upperDesc.Contains("SCHOOL") || upperDesc.Contains("ACADEMY") || 
                          upperDesc.Contains("EXAM") || upperDesc.Contains("UNIVERSITY") ||
                          upperDesc.Contains("UDEMY") || upperDesc.Contains("COURSERA") ||
                          upperDesc.Contains("UNACADEMY") || upperDesc.Contains("EDUCATION") ||
                          upperDesc.Contains("FEE") || upperDesc.Contains("BOOKS") ||
                          upperDesc.Contains("STATIONERY")))
        {
            result.TransactionType = "Expense";
            result.Category = "Education / Coaching (AICCC)";
            result.CleanMerchant = ExtractMerchantFromUpi(desc) ?? "Education / Coaching (AICCC)";
            result.ConfidenceScore = 0.94;
            result.Source = "KeywordMatch";
            result.ReviewStatus = "HighConfidence";
            return result;
        }

        // G. Shopping & Groceries (DMart, Supermarkets, Kirana, Fruits, Flowers, Vegetables, Stores)
        if (!isCredit && (upperDesc.Contains("GROCERY") || upperDesc.Contains("PROVISION") || 
                          upperDesc.Contains("KIRANA") || upperDesc.Contains("SUPERMARKET") || 
                          upperDesc.Contains("SUPERMA") || upperDesc.Contains("AVENUE") ||
                          upperDesc.Contains("DMART") || upperDesc.Contains("D-MART") ||
                          upperDesc.Contains("BLINKIT") || upperDesc.Contains("ZEPTO") || 
                          upperDesc.Contains("INSTAMART") || upperDesc.Contains("MORE RETAIL") || 
                          upperDesc.Contains("BIGBASKET") || upperDesc.Contains("RELIANCE FRESH") || 
                          upperDesc.Contains("SMART BAZAAR") || upperDesc.Contains("AMAZON") || 
                          upperDesc.Contains("FLIPKART") || upperDesc.Contains("MYNTRA") || 
                          upperDesc.Contains("AJIO") || upperDesc.Contains("NYKAA") || 
                          upperDesc.Contains("MEESHO") || upperDesc.Contains("ZARA") || 
                          upperDesc.Contains("H&M") || upperDesc.Contains("DECATHLON") || 
                          upperDesc.Contains("CROMA") || upperDesc.Contains("SHOPPING") || 
                          upperDesc.Contains("MALL") || upperDesc.Contains("CLOTHING") || 
                          upperDesc.Contains("APPAREL") || upperDesc.Contains("CMR") ||
                          upperDesc.Contains("NATURALS") || upperDesc.Contains("FRUIT") ||
                          upperDesc.Contains("FRUITS") || upperDesc.Contains("FLOWER") ||
                          upperDesc.Contains("FLOWERS") || upperDesc.Contains("VEGETABLE") ||
                          upperDesc.Contains("VEGETABLES") || upperDesc.Contains("SABZI") ||
                          upperDesc.Contains("STORE") || upperDesc.Contains("STORES") ||
                          upperDesc.Contains("SHOP") || upperDesc.Contains("SHOPS") ||
                          upperDesc.Contains("MART") || upperDesc.Contains("BAZAAR") ||
                          upperDesc.Contains("BAZAR") || upperDesc.Contains("MILK") ||
                          upperDesc.Contains("DAIRY") || upperDesc.Contains("POOJA") ||
                          upperDesc.Contains("PUJA") || upperDesc.Contains("MEDA") ||
                          upperDesc.Contains("RELIANCE DIGITAL") || upperDesc.Contains("WHOLESALE")))
        {
            result.TransactionType = "Expense";
            result.Category = "Shopping & Groceries";
            result.CleanMerchant = ExtractMerchantFromUpi(desc) ?? "Shopping & Groceries";
            result.ConfidenceScore = 0.95;
            result.Source = "KeywordMatch";
            result.ReviewStatus = "HighConfidence";
            return result;
        }

        // H. Food & Dining (Restaurants, Cafes, Bakeries, Tiffins, Chicken, Meat, Sweets, Drinks)
        if (!isCredit && (upperDesc.Contains("SWIGGY") || upperDesc.Contains("ZOMATO") || 
                          upperDesc.Contains("RESTAURANT") || upperDesc.Contains("CAFE") || 
                          upperDesc.Contains("HOTEL") || upperDesc.Contains("BAKERY") || 
                          upperDesc.Contains("DHABA") || upperDesc.Contains("PIZZA") || 
                          upperDesc.Contains("BURGER") || upperDesc.Contains("SWEETS") || 
                          upperDesc.Contains("SWEET") || upperDesc.Contains("TEA STALL") || 
                          upperDesc.Contains("CHAI") || upperDesc.Contains("COFFEE") || 
                          upperDesc.Contains("SNACKS") || upperDesc.Contains("FOOD") ||
                          upperDesc.Contains("DINING") || upperDesc.Contains("CHICKEN") ||
                          upperDesc.Contains("MUTTON") || upperDesc.Contains("MEAT") ||
                          upperDesc.Contains("FISH") || upperDesc.Contains("TIFFIN") ||
                          upperDesc.Contains("TIFFINS") || upperDesc.Contains("MESS") ||
                          upperDesc.Contains("CANTEEN") || upperDesc.Contains("BIRYANI") ||
                          upperDesc.Contains("BIRIYANI") || upperDesc.Contains("JELEBI") ||
                          upperDesc.Contains("JALEBI") || upperDesc.Contains("ICE CREAM") ||
                          upperDesc.Contains("ICECREAM") || upperDesc.Contains("COOL DRINK") ||
                          upperDesc.Contains("COOLDRIN") || upperDesc.Contains("KITCHEN") ||
                          upperDesc.Contains("JUICE") || upperDesc.Contains("MOMO") ||
                          upperDesc.Contains("PTYES")))
        {
            result.TransactionType = "Expense";
            result.Category = "Food & Dining";
            result.CleanMerchant = ExtractMerchantFromUpi(desc) ?? "Food & Dining";
            result.ConfidenceScore = 0.95;
            result.Source = "KeywordMatch";
            result.ReviewStatus = "HighConfidence";
            return result;
        }

        // I. Family & Relatives -> Friends & Family
        if (!isCredit && (upperDesc.Contains("ANNA") || upperDesc.Contains("AKKA") || 
                          upperDesc.Contains("THAMMUDU") || upperDesc.Contains("CHELLI") || 
                          upperDesc.Contains("AMMA") || upperDesc.Contains("NANNA") || 
                          upperDesc.Contains("BAMARDHI") || upperDesc.Contains("BAVA") || 
                          upperDesc.Contains("CHITTHI") || upperDesc.Contains("BABAI") || 
                          upperDesc.Contains("PEDDANNA") || upperDesc.Contains("BHAI") || 
                          upperDesc.Contains("BHABHI") || upperDesc.Contains("DIDI") || 
                          upperDesc.Contains("MUMMY") || upperDesc.Contains("PAPA") || 
                          upperDesc.Contains("BROTHER") || upperDesc.Contains("SISTER") ||
                          upperDesc.Contains("KOTAM") || upperDesc.Contains("KALAVATHI") || 
                          upperDesc.Contains("DEVENDRA REDDY") || upperDesc.Contains("SOWMITH") ||
                          upperDesc.Contains("SANDEEP BAMARDHI")))
        {
            result.TransactionType = "Expense";
            result.Category = "Friends & Family";
            result.SubCategory = "Family Support";
            result.CleanMerchant = ExtractMerchantFromUpi(desc) ?? "Friends & Family";
            result.ConfidenceScore = 0.95;
            result.Source = "KeywordMatch";
            result.ReviewStatus = "HighConfidence";
            return result;
        }

        // J. Loans (Kreditbee, MoneyView, Cashe, EarlySalary, Navi, Bajaj, EMI, Loans)
        if (!isCredit && (upperDesc.Contains("KREDITBEE") || upperDesc.Contains("KBYESB") ||
                          upperDesc.Contains("MONEYVIEW") || upperDesc.Contains("CASHE") ||
                          upperDesc.Contains("KISHT") || upperDesc.Contains("FIBE") ||
                          upperDesc.Contains("EARLYSALARY") || upperDesc.Contains("NAVI") ||
                          upperDesc.Contains("MUTHOOT") || upperDesc.Contains("MANAPPURAM") ||
                          upperDesc.Contains("BAJAJ FINANCE") || upperDesc.Contains("HOME CREDIT") ||
                          upperDesc.Contains("TATA CAPITAL") || upperDesc.Contains("CHOLA") ||
                          upperDesc.Contains("LOAN") || upperDesc.Contains("REPAYMENT") || 
                          upperDesc.Contains("HAND LOAN") || upperDesc.Contains("CHIT") || 
                          upperDesc.Contains("CHITTY") || upperDesc.Contains("INTEREST") || 
                          upperDesc.Contains("DEBT") || upperDesc.Contains("SETTLEMENT") || 
                          upperDesc.Contains("BORROW") || upperDesc.Contains("LEND") ||
                          upperDesc.Contains("VANAMALA") || upperDesc.Contains("CHENNA KRISHNA") ||
                          (debit >= 35000 && (upperDesc.Contains("PAID TO") || upperDesc.Contains("SENT TO")))))
        {
            result.TransactionType = "Loan Payment";
            result.Category = "Loans";
            result.SubCategory = upperDesc.Contains("EMI") ? "Loan EMI" : "Personal Loan Payment";
            result.CleanMerchant = ExtractMerchantFromUpi(desc) ?? "Loan Payment";
            result.ConfidenceScore = 0.95;
            result.Source = "KeywordMatch";
            result.ReviewStatus = "HighConfidence";
            return result;
        }

        // L. Fuel / Petrol Pumps
        if (!isCredit && (upperDesc.Contains("PETROL") || upperDesc.Contains("DIESEL") || 
                          upperDesc.Contains("FUEL") || upperDesc.Contains("HPCL") || 
                          upperDesc.Contains("BPCL") || upperDesc.Contains("IOCL") || 
                          upperDesc.Contains("INDIAN OIL") || upperDesc.Contains("SHELL") ||
                          upperDesc.Contains("PETROL PUMP") || upperDesc.Contains("AUTO FUEL")))
        {
            result.TransactionType = "Expense";
            result.Category = "Fuel";
            result.CleanMerchant = ExtractMerchantFromUpi(desc) ?? "Fuel / Petrol Pump";
            result.ConfidenceScore = 0.95;
            result.Source = "KeywordMatch";
            result.ReviewStatus = "HighConfidence";
            return result;
        }

        // M. Travel & Transport (Ixigo, TicketSimply, ConfirmTkt, IRCTC, RedBus, Uber, Ola, Rapido, etc.)
        if (!isCredit && (upperDesc.Contains("IXIGO") || upperDesc.Contains("TICKETSIMPLY") ||
                          upperDesc.Contains("CONFIRMTKT") || upperDesc.Contains("UBER") || 
                          upperDesc.Contains("OLA") || upperDesc.Contains("RAPIDO") || 
                          upperDesc.Contains("IRCTC") || upperDesc.Contains("RAILWAY") || 
                          upperDesc.Contains("MAKEMYTRIP") || upperDesc.Contains("YATRA") || 
                          upperDesc.Contains("REDBUS") || upperDesc.Contains("ABHIBUS") ||
                          upperDesc.Contains("GOIBIBO") || upperDesc.Contains("EASEMYTRIP") ||
                          upperDesc.Contains("INDIGO") || upperDesc.Contains("AIR INDIA") || 
                          upperDesc.Contains("FASTAG") || upperDesc.Contains("METRO") || 
                          upperDesc.Contains("CAB") || upperDesc.Contains("TAXI") || 
                          upperDesc.Contains("AUTO") || upperDesc.Contains("TOLL") ||
                          upperDesc.Contains("TRAVEL") || upperDesc.Contains("TICKET")))
        {
            result.TransactionType = "Expense";
            result.Category = "Travel & Transport";
            result.CleanMerchant = ExtractMerchantFromUpi(desc) ?? "Travel & Transport";
            result.ConfidenceScore = 0.95;
            result.Source = "KeywordMatch";
            result.ReviewStatus = "HighConfidence";
            return result;
        }

        // N. Rent & PG Payments
        if (!isCredit && (upperDesc.Contains("RENT") || upperDesc.Contains("PG FEE") || 
                          upperDesc.Contains("HOSTEL") || upperDesc.Contains("NOBROKER") || 
                          upperDesc.Contains("MAGICBRICKS") || upperDesc.Contains("ROOM RENT")))
        {
            result.TransactionType = "Expense";
            result.Category = "Rent";
            result.CleanMerchant = "Room Rent / PG Fees";
            result.ConfidenceScore = 0.92;
            result.Source = "KeywordMatch";
            result.ReviewStatus = "HighConfidence";
            return result;
        }

        // O. Health & Medical
        if (!isCredit && (upperDesc.Contains("HOSPITAL") || upperDesc.Contains("PHARMACY") || 
                          upperDesc.Contains("CLINIC") || upperDesc.Contains("MEDICAL") || 
                          upperDesc.Contains("APOLLO") || upperDesc.Contains("MEDPLUS") || 
                          upperDesc.Contains("1MG") || upperDesc.Contains("NETMEDS") || 
                          upperDesc.Contains("PHARMEASY") || upperDesc.Contains("DOCTOR") ||
                          upperDesc.Contains("DIAGNOSTIC") || upperDesc.Contains("LAB")))
        {
            result.TransactionType = "Expense";
            result.Category = "Health & Medical";
            result.CleanMerchant = ExtractMerchantFromUpi(desc) ?? "Health & Medical";
            result.ConfidenceScore = 0.94;
            result.Source = "KeywordMatch";
            result.ReviewStatus = "HighConfidence";
            return result;
        }

        // P. Entertainment & Digital Services
        if (!isCredit && (upperDesc.Contains("GOOGLE *") || upperDesc.Contains("GOOGLE CHROME") ||
                          upperDesc.Contains("GOOGLE PLAY") || upperDesc.Contains("NETFLIX") || 
                          upperDesc.Contains("SPOTIFY") || upperDesc.Contains("PRIME VIDEO") || 
                          upperDesc.Contains("HOTSTAR") || upperDesc.Contains("BOOKMYSHOW") || 
                          upperDesc.Contains("PVR") || upperDesc.Contains("INOX") || 
                          upperDesc.Contains("CINEMA") || upperDesc.Contains("MOVIE") || 
                          upperDesc.Contains("YOUTUBE") || upperDesc.Contains("GAMING") || 
                          upperDesc.Contains("STEAM") || upperDesc.Contains("CHROME")))
        {
            result.TransactionType = "Expense";
            result.Category = "Entertainment & Digital";
            result.CleanMerchant = ExtractMerchantFromUpi(desc) ?? "Entertainment & Digital";
            result.ConfidenceScore = 0.94;
            result.Source = "KeywordMatch";
            result.ReviewStatus = "HighConfidence";
            return result;
        }

        // Q. Credit Card Bill Payment
        if (!isCredit && (upperDesc.Contains("CREDIT CARD") || upperDesc.Contains("CC PYMT") || 
                          upperDesc.Contains("CRED ") || upperDesc.Contains("CC PAYMENT") || 
                          upperDesc.Contains("CARD BILL")))
        {
            result.TransactionType = "Credit Card Payment";
            result.Category = "Bills & Utilities";
            result.CleanMerchant = "Credit Card Bill Payment";
            result.ConfidenceScore = 0.95;
            result.Source = "KeywordMatch";
            result.ReviewStatus = "HighConfidence";
            return result;
        }

        // R. Loans, EMIs (Additional fallback)
        if (!isCredit && (upperDesc.Contains("EMI") || upperDesc.Contains("LOAN") || 
                          upperDesc.Contains("NACH") || upperDesc.Contains("ACH-") || 
                          upperDesc.Contains("BAJAJ FINANCE") || upperDesc.Contains("HDFC LOAN")))
        {
            result.TransactionType = "Loan Payment";
            result.Category = "Loans";
            result.SubCategory = "Loan EMI";
            result.CleanMerchant = ExtractMerchantFromUpi(desc) ?? "Loan Payment / EMI";
            result.ConfidenceScore = 0.92;
            result.Source = "KeywordMatch";
            result.ReviewStatus = "HighConfidence";
            return result;
        }

        // S. Investments & Mutual Funds
        if (!isCredit && (upperDesc.Contains("MUTUAL FUND") || upperDesc.Contains("MF-") || 
                          upperDesc.Contains("SIP") || upperDesc.Contains("SECURITIES") || 
                          upperDesc.Contains("EQUITY") || upperDesc.Contains("STOCKS")))
        {
            result.TransactionType = "Investment";
            result.Category = "Other";
            result.CleanMerchant = "Mutual Fund / SIP";
            result.ConfidenceScore = 0.88;
            result.Source = "KeywordMatch";
            result.ReviewStatus = "NeedsReview";
            return result;
        }

        // T. Personal & Friend Transfers / Peer Transfers via UPI
        var upiMerchant = ExtractMerchantFromUpi(desc);
        if (!string.IsNullOrEmpty(upiMerchant))
        {
            result.CleanMerchant = upiMerchant;
            if (isCredit)
            {
                result.TransactionType = "Income";
                result.Category = "Other Income";
                result.ConfidenceScore = 0.85;
                result.Source = "KeywordMatch";
                result.ReviewStatus = "HighConfidence";
            }
            else
            {
                // Smart category resolution from extracted merchant name or full description
                var guessedCat = GuessCategoryFromWords(upperDesc);
                if (guessedCat.Equals("Other", StringComparison.OrdinalIgnoreCase))
                {
                    guessedCat = GuessCategoryFromWords(upiMerchant.ToUpperInvariant());
                }

                if (!guessedCat.Equals("Other", StringComparison.OrdinalIgnoreCase))
                {
                    result.TransactionType = "Expense";
                    result.Category = guessedCat;
                    result.ConfidenceScore = 0.90;
                    result.Source = "KeywordMatch";
                    result.ReviewStatus = "HighConfidence";
                }
                else
                {
                    result.TransactionType = "Expense";
                    result.Category = "Friends & Family";
                    result.ConfidenceScore = 0.85;
                    result.Source = "KeywordMatch";
                    result.ReviewStatus = "HighConfidence";
                }
            }
            return result;
        }

        // --- Level 3: Fallback / Unknown ---
        result.CleanMerchant = CleanMerchantName(desc);
        result.TransactionType = isCredit ? "Income" : "Expense";
        result.Category = isCredit ? "Salary" : "Other";
        result.ConfidenceScore = 0.40;
        result.Source = "AIHeuristic";
        result.ReviewStatus = "NeedsReview";

        return result;
    }

    private static string DetectPaymentMethod(string upperDesc)
    {
        string bankSuffix = "";
        if (upperDesc.Contains("HDFC")) bankSuffix = " (HDFC)";
        else if (upperDesc.Contains("SBI") || upperDesc.Contains("STATE BANK")) bankSuffix = " (SBI)";
        else if (upperDesc.Contains("ICICI")) bankSuffix = " (ICICI)";
        else if (upperDesc.Contains("AXIS")) bankSuffix = " (Axis)";
        else if (upperDesc.Contains("KOTAK")) bankSuffix = " (Kotak)";
        else if (upperDesc.Contains("PNB") || upperDesc.Contains("PUNJAB")) bankSuffix = " (PNB)";
        else if (upperDesc.Contains("BOB") || upperDesc.Contains("BARODA")) bankSuffix = " (BOB)";
        else if (upperDesc.Contains("CANARA")) bankSuffix = " (Canara)";

        if (upperDesc.Contains("UPI")) return $"UPI{bankSuffix}";
        if (upperDesc.Contains("ATM") || upperDesc.Contains("NFS")) return $"ATM{bankSuffix}";
        if (upperDesc.Contains("IMPS")) return $"IMPS{bankSuffix}";
        if (upperDesc.Contains("NEFT")) return $"NEFT{bankSuffix}";
        if (upperDesc.Contains("RTGS")) return $"RTGS{bankSuffix}";
        if (upperDesc.Contains("POS") || upperDesc.Contains("ECOM") || upperDesc.Contains("DEBIT CARD"))
            return $"Debit Card{bankSuffix}";
        if (upperDesc.Contains("NACH") || upperDesc.Contains("ACH"))
            return $"Net Banking{bankSuffix}";
        return string.IsNullOrEmpty(bankSuffix) ? "Bank Transfer" : $"Bank Transfer{bankSuffix}";
    }

    private static string? ExtractUpiOrUtr(string desc, string? refNumber)
    {
        if (!string.IsNullOrWhiteSpace(refNumber))
            return refNumber.Trim();

        // Regex for UPI 12-digit reference or alphanumeric UTR: e.g. "UPI/432109876543/..."
        var match = Regex.Match(desc, @"UPI[/-]([0-9]{12})", RegexOptions.IgnoreCase);
        if (match.Success) return match.Groups[1].Value;

        var utrMatch = Regex.Match(desc, @"\b([0-9]{12})\b");
        if (utrMatch.Success) return utrMatch.Groups[1].Value;

        var impsMatch = Regex.Match(desc, @"IMPS[/-]([0-9A-Za-z]+)", RegexOptions.IgnoreCase);
        if (impsMatch.Success) return impsMatch.Groups[1].Value;

        return null;
    }

    private static string? ExtractMerchantFromUpi(string desc)
    {
        // 1. Natural language expressions: Paid to X, Payment to X, Transfer to X, Received from X
        var pMatch = Regex.Match(desc, @"(?:Paid to|Payment to|Transfer to|Sent to|Received from|Transfer from)\s+([A-Za-z0-9\s&.]+?)(?:[-/,]|$)", RegexOptions.IgnoreCase);
        if (pMatch.Success && pMatch.Groups[1].Value.Trim().Length > 2)
        {
            var raw = pMatch.Groups[1].Value.Trim();
            if (!raw.Equals("P2A", StringComparison.OrdinalIgnoreCase) &&
                !raw.Equals("P2P", StringComparison.OrdinalIgnoreCase) &&
                !raw.Equals("PAYMENT", StringComparison.OrdinalIgnoreCase))
            {
                return CleanMerchantName(raw);
            }
        }

        // 2. Typical Indian UPI pattern: UPI/CR/123456789012/Merchant Name/Bank/upi_id
        // or UPI/123456789012/Merchant Name/...
        var match = Regex.Match(desc, @"UPI(?:/[A-Z0-9]+/[0-9]+|-[0-9]+)?/([^/]+)/", RegexOptions.IgnoreCase);
        if (match.Success && match.Groups[1].Value.Length > 2)
        {
            var raw = match.Groups[1].Value.Trim();
            if (!raw.Equals("P2A", StringComparison.OrdinalIgnoreCase) && 
                !raw.Equals("P2P", StringComparison.OrdinalIgnoreCase) &&
                !raw.Equals("PAYMENT", StringComparison.OrdinalIgnoreCase))
            {
                return CleanMerchantName(raw);
            }
        }

        // 3. VPA match: merchant@bank
        var atMatch = Regex.Match(desc, @"([a-zA-Z0-9._-]+)@([a-zA-Z]+)");
        if (atMatch.Success)
        {
            return CleanMerchantName(atMatch.Groups[1].Value);
        }

        return null;
    }

    private static string ExtractPayerName(string desc, string fallback)
    {
        var cleaned = CleanMerchantName(desc);
        return string.IsNullOrWhiteSpace(cleaned) ? fallback : cleaned;
    }

    private static string GuessCategoryFromWords(string upper)
    {
        // Fuel
        if (upper.Contains("PETROL") || upper.Contains("DIESEL") || upper.Contains("FUEL") || 
            upper.Contains("HPCL") || upper.Contains("BPCL") || upper.Contains("IOCL") || 
            upper.Contains("INDIAN OIL") || upper.Contains("SHELL"))
            return "Fuel";

        // Education
        if (upper.Contains("AICCC") || upper.Contains("COLLEGE") || upper.Contains("SCHOOL") || 
            upper.Contains("TUITION") || upper.Contains("COACHING") || upper.Contains("FEE") || 
            upper.Contains("EDUCATION") || upper.Contains("UDEMY") || upper.Contains("COURSERA") || 
            upper.Contains("BOOK"))
            return "Education / Coaching (AICCC)";

        // Food & Dining
        if (upper.Contains("FOOD") || upper.Contains("REST") || upper.Contains("HOTEL") || 
            upper.Contains("BAKERY") || upper.Contains("CAFE") || upper.Contains("SWEETS") ||
            upper.Contains("SWEET") || upper.Contains("SWIGGY") || upper.Contains("ZOMATO") || 
            upper.Contains("DINING") || upper.Contains("PIZZA") || upper.Contains("BURGER") || 
            upper.Contains("CHAI") || upper.Contains("TEA") || upper.Contains("CHICKEN") ||
            upper.Contains("MUTTON") || upper.Contains("MEAT") || upper.Contains("FISH") ||
            upper.Contains("TIFFIN") || upper.Contains("TIFFINS") || upper.Contains("MESS") ||
            upper.Contains("CANTEEN") || upper.Contains("JELEBI") || upper.Contains("JALEBI") ||
            upper.Contains("ICE CREAM") || upper.Contains("ICECREAM") || upper.Contains("COOL DRINK") ||
            upper.Contains("COOLDRIN") || upper.Contains("KITCHEN") || upper.Contains("BIRYANI") ||
            upper.Contains("BIRIYANI") || upper.Contains("MOMO") || upper.Contains("SNACKS") ||
            upper.Contains("PTYES"))
            return "Food & Dining";

        // Shopping, Groceries, DMart, Stores, Fruits & Flowers
        if (upper.Contains("MEDA") || upper.Contains("MART") || upper.Contains("STORE") || 
            upper.Contains("STORES") || upper.Contains("SUPERMARKET") || upper.Contains("SUPERMA") ||
            upper.Contains("AVENUE") || upper.Contains("KIRANA") || upper.Contains("PROVISION") || 
            upper.Contains("BLINKIT") || upper.Contains("ZEPTO") || upper.Contains("DMART") || 
            upper.Contains("D-MART") || upper.Contains("GROCERY") || upper.Contains("CLOTH") || 
            upper.Contains("FASHION") || upper.Contains("MALL") || upper.Contains("BAZAR") || 
            upper.Contains("BAZAAR") || upper.Contains("SHOPPING") || upper.Contains("SHOP") || 
            upper.Contains("SHOPS") || upper.Contains("AMAZON") || upper.Contains("FLIPKART") || 
            upper.Contains("MYNTRA") || upper.Contains("AJIO") || upper.Contains("RETAIL") || 
            upper.Contains("APPAREL") || upper.Contains("FRUIT") || upper.Contains("FRUITS") ||
            upper.Contains("FLOWER") || upper.Contains("FLOWERS") || upper.Contains("VEGETABLE") ||
            upper.Contains("VEGETABLES") || upper.Contains("SABZI") || upper.Contains("MILK") ||
            upper.Contains("DAIRY") || upper.Contains("POOJA") || upper.Contains("PUJA") ||
            upper.Contains("CMR") || upper.Contains("NATURALS") || upper.Contains("WHOLESALE"))
            return "Shopping & Groceries";

        // Travel & Transport
        if (upper.Contains("IXIGO") || upper.Contains("TICKETSIMPLY") || upper.Contains("CONFIRMTKT") ||
            upper.Contains("IRCTC") || upper.Contains("RAILWAY") || upper.Contains("UBER") || 
            upper.Contains("OLA") || upper.Contains("RAPIDO") || upper.Contains("REDBUS") || 
            upper.Contains("ABHIBUS") || upper.Contains("MAKEMYTRIP") || upper.Contains("GOIBIBO") || 
            upper.Contains("EASEMYTRIP") || upper.Contains("FASTAG") || upper.Contains("METRO") || 
            upper.Contains("TOLL") || upper.Contains("CAB") || upper.Contains("TAXI") || 
            upper.Contains("AUTO") || upper.Contains("TRAVEL") || upper.Contains("TICKET"))
            return "Travel & Transport";

        // Loans
        if (upper.Contains("KREDITBEE") || upper.Contains("KBYESB") || upper.Contains("MONEYVIEW") ||
            upper.Contains("CASHE") || upper.Contains("KISHT") || upper.Contains("FIBE") ||
            upper.Contains("EARLYSALARY") || upper.Contains("NAVI") || upper.Contains("MUTHOOT") ||
            upper.Contains("MANAPPURAM") || upper.Contains("BAJAJ FINANCE") || upper.Contains("HOME CREDIT") ||
            upper.Contains("TATA CAPITAL") || upper.Contains("CHOLA") || upper.Contains("LOAN") || 
            upper.Contains("REPAYMENT") || upper.Contains("HAND LOAN") || upper.Contains("CHIT") || 
            upper.Contains("CHITTY") || upper.Contains("INTEREST") || upper.Contains("DEBT") ||
            upper.Contains("BORROW") || upper.Contains("LEND") || upper.Contains("VANAMALA") || 
            upper.Contains("CHENNA KRISHNA") || upper.Contains("EMI"))
            return "Loans";

        // Bills & Utilities
        if (upper.Contains("ELECTRIC") || upper.Contains("POWER") || upper.Contains("WATER") ||
            upper.Contains("GAS") || upper.Contains("BILL") || upper.Contains("RECHARGE") ||
            upper.Contains("BROADBAND") || upper.Contains("AIRTEL") || upper.Contains("JIO") ||
            upper.Contains("WIFI") || upper.Contains("BHARAT CONNECT") || upper.Contains("BBPS") ||
            upper.Contains("BILLDESK") || upper.Contains("DTH") || upper.Contains("FIBER") ||
            upper.Contains("PROTEAN"))
            return "Bills & Utilities";

        // Health & Medical
        if (upper.Contains("HOSPITAL") || upper.Contains("PHARMACY") || upper.Contains("CLINIC") ||
            upper.Contains("MEDICAL") || upper.Contains("MEDICA") || upper.Contains("DOCTOR") ||
            upper.Contains("APOLLO") || upper.Contains("MEDPLUS") || upper.Contains("1MG") ||
            upper.Contains("NETMEDS") || upper.Contains("PHARMEASY"))
            return "Health & Medical";

        // Entertainment & Digital
        if (upper.Contains("GOOGLE") || upper.Contains("CHROME") || upper.Contains("NETFLIX") || 
            upper.Contains("SPOTIFY") || upper.Contains("PRIME") || upper.Contains("HOTSTAR") || 
            upper.Contains("CINEMA") || upper.Contains("MOVIE") || upper.Contains("ENTERTAINMENT") || 
            upper.Contains("PVR") || upper.Contains("INOX") || upper.Contains("YOUTUBE"))
            return "Entertainment & Digital";

        // Family & Relatives
        if (upper.Contains("ANNA") || upper.Contains("AKKA") || upper.Contains("THAMMUDU") || 
            upper.Contains("CHELLI") || upper.Contains("AMMA") || upper.Contains("NANNA") || 
            upper.Contains("BAMARDHI") || upper.Contains("BAVA") || upper.Contains("KOTAM") || 
            upper.Contains("KALAVATHI") || upper.Contains("DEVENDRA REDDY") || upper.Contains("SOWMITH"))
            return "Family & Relatives";

        return "Other";
    }

    private static string CleanMerchantName(string raw)
    {
        if (string.IsNullOrWhiteSpace(raw)) return "Merchant";
        // Remove common noisy prefixes
        var cleaned = Regex.Replace(raw, @"^(UPI|POS|NEFT|IMPS|RTGS|TRANSFER|ACH|NACH|INB)[/-:\s]+", "", RegexOptions.IgnoreCase);
        cleaned = Regex.Replace(cleaned, @"[/-]\d{6,}[/-]?", " ");
        cleaned = Regex.Replace(cleaned, @"@\w+", " ");
        cleaned = Regex.Replace(cleaned, @"\s+", " ").Trim();
        return cleaned.Length > 0 ? cleaned : "Merchant";
    }
}
