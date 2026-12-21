using System.Net.Http.Headers;
using System.Text;
using System.Text.Json;

namespace FinanceApi.Services;

public class SmsService : ISmsService
{
    private readonly IConfiguration _config;
    private readonly ILogger<SmsService> _logger;
    private readonly HttpClient _httpClient;

    public SmsService(IConfiguration config, ILogger<SmsService> logger, HttpClient httpClient)
    {
        _config = config;
        _logger = logger;
        _httpClient = httpClient;
    }

    public async Task<bool> SendOtpAsync(string phoneNumber, string otp)
    {
        var fast2SmsKey = _config["SmsSettings:Fast2SmsApiKey"];
        var twilioSid = _config["SmsSettings:TwilioAccountSid"];
        var twilioToken = _config["SmsSettings:TwilioAuthToken"];
        var twilioFrom = _config["SmsSettings:TwilioFromNumber"];

        // 1. If Fast2SMS Key is configured
        if (!string.IsNullOrWhiteSpace(fast2SmsKey))
        {
            try
            {
                var digitsOnly = new string(phoneNumber.Where(char.IsDigit).ToArray());
                if (digitsOnly.StartsWith("91") && digitsOnly.Length == 12)
                {
                    digitsOnly = digitsOnly.Substring(2);
                }

                var url = $"https://www.fast2sms.com/dev/bulkV2?authorization={fast2SmsKey}&route=otp&variables_values={otp}&numbers={digitsOnly}";
                var response = await _httpClient.GetAsync(url);
                if (response.IsSuccessStatusCode)
                {
                    _logger.LogInformation("Fast2SMS OTP sent successfully to {Phone}", phoneNumber);
                    return true;
                }
                _logger.LogWarning("Fast2SMS failed with status {Status}: {Body}", response.StatusCode, await response.Content.ReadAsStringAsync());
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error sending SMS via Fast2SMS");
            }
        }

        // 2. If Twilio is configured
        if (!string.IsNullOrWhiteSpace(twilioSid) && !string.IsNullOrWhiteSpace(twilioToken) && !string.IsNullOrWhiteSpace(twilioFrom))
        {
            try
            {
                var requestUrl = $"https://api.twilio.com/2010-04-01/Accounts/{twilioSid}/Messages.json";
                var authBytes = Encoding.ASCII.GetBytes($"{twilioSid}:{twilioToken}");
                var authHeader = new AuthenticationHeaderValue("Basic", Convert.ToBase64String(authBytes));

                var content = new FormUrlEncodedContent(new[]
                {
                    new KeyValuePair<string, string>("To", phoneNumber),
                    new KeyValuePair<string, string>("From", twilioFrom),
                    new KeyValuePair<string, string>("Body", $"Your Personal Finance verification code is {otp}. Valid for 5 minutes. Do not share this with anyone.")
                });

                var request = new HttpRequestMessage(HttpMethod.Post, requestUrl)
                {
                    Headers = { Authorization = authHeader },
                    Content = content
                };

                var response = await _httpClient.SendAsync(request);
                if (response.IsSuccessStatusCode)
                {
                    _logger.LogInformation("Twilio OTP sent successfully to {Phone}", phoneNumber);
                    return true;
                }
                _logger.LogWarning("Twilio SMS failed with status {Status}: {Body}", response.StatusCode, await response.Content.ReadAsStringAsync());
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error sending SMS via Twilio");
            }
        }

        // 3. Built-in Production/Development Log Provider
        _logger.LogInformation("==================================================");
        _logger.LogInformation("📱 [SMS GATEWAY DISPATCH]");
        _logger.LogInformation("To: {PhoneNumber}", phoneNumber);
        _logger.LogInformation("Code: {Otp}", otp);
        _logger.LogInformation("Text: Your Personal Finance verification code is {Otp}. Valid for 5 minutes.", otp);
        _logger.LogInformation("==================================================");

        return true;
    }
}
