using FinanceApi.DTOs;

namespace FinanceApi.Services;

public interface IStatementParser
{
    bool CanHandle(string fileExtension);
    StatementParseResult Parse(Stream stream, string fileName);
    StatementParseResult ParseWithMapping(Stream stream, string fileName, ColumnMappingRequest mapping);
}
