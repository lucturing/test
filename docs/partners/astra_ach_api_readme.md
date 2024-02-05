
# Astra+Zeta ACH health check API
This provides as documentation for the Zeta implementation of the ACH Credit health check API for use by Astra in the account -> card instant disbursement flow
  

## Urls
Production: https://card-pt.askzeta.com/api/astra
Sandbox: https://bp-preprod.askzeta.com/api/astra

## Content Type
The Zeta API expects and returns `application/json`

## Authentication
Zeta will provide Astra with Sandbox and Production Client ID and Client Secrets. Authentication can be handled two ways however Astra prefers:

### Query Parameters
In this method, you can provide a `client_id` and a `client_secret` in your query parameters
```bash
curl 'https://bp-preprod.askzeta.com/api/astra/transfers/ID?client_id=CLIENT_ID&client_secret=CLIENT_SECRET'
```
### Authorization Headers
In this method, you can provide a request header for `Authorization` to include a Bearer value with a Base64 encoding (strict) of the string `CLIENT_ID:CLIENT_SECRET`.
Example:
```ruby
Base64.urlsafe_encode64('abc:123')
=> "YWJjOjEyMw=="
```

```bash
curl -H "Authorization: Bearer YWJjOjEyMw==" 'https://bp-preprod.askzeta.com/api/astra/transfers/ID'
```

# GET transfers/:id
Given an ID (provided to Astra by Zeta) that looks like `zeta_1234`

Response:
```
{
  addenda: 'ACH Credit abc123def456', # String
  trace_number: 'ach_123456', # String
  amount: 12.06, # Float (2 decimals)
  status: 'sent', # String - see below
  type_of_payment: 'ach_credit', # String - one of `ach_credit` or `ach_debit`
  destination: '00000000' # String - the Astra FBO account number
}
```
### Status values
The value provided for status changes over time:

- `hold` indicates that Zeta has not completed processing on this ACH. In this condition, don't proceed with disbursement, but check back within a few minutes for the status to change.
- `pending` indicates that the ACH has been sent to our banking provider, but has not yet been fully processed. At this stage, a hold has been placed on the funds in the account to prevent NSFs from occurring. **This state can be honored**
- `sent` indicates that the ACH has been processed and sent to the network. This state is terminal. **This state can be honored**
- `processing` Indicates that the ACH has started processing with our banking provider. **This state can be honored**
- `canceled` indicates the ACH was canceled, either by Zeta or by the User. This state is terminal. This is a **failure state** - do not honor.
-  `error` indicates the ACH has errored out during processing, either by Zeta or our banking partner. This state is terminal. This is a **failure state** - do not honor.

To clarify, the states `pending`, `processing` and `sent`are healthy states. The funds have been placed on hold on the Ledger side to protect from NSFs.

### Testing
You can verify the data output by using the value `zeta_50796` as the ID value with sandbox credentials.


# GET customers/:id
Given an ID (provided by Astra)

Response:
```
{
  customer_id: 'abc123def456', # String
  first_name: 'Kevin', # String
  last_name: 'Hopkins, # String
  phone: '+12020202020', # String
  lastAuthenticationTime: '2024-02-05T21:03:45Z', # ISO8601 String
}
```