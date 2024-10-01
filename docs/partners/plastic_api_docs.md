
# Zeta Plastic CDE API
This provides as documentation for Zeta's Card Data Environment provided as segmented controls for PCI DSS Level 3 compliance.
  

## Urls
Production: https://plastic.askzeta-apps.com

## Content Type
The Zeta API expects and returns `application/json`

## Authentication
Zeta supports different authentication methods depending on if you're accessing the API as an end-user or via server-to-server integrations.

### End-User method
In this method, you must provide a `user_token` and a `duuid` in your query parameters
```bash
curl 'https://plastic.askzeta-apps.com/cards?id=${cardId}&duuid=${duuid}&user_token=${loginToken}'
```

The `user_token` is the JWT provided by Zeta's authentication and identity system. The `duuid` is a device fingerprint that has been 2FA restricted and is only available on device.

### API Client method
In this method, you must provide `client_id` and `client_secret` as query parameters.

```bash
curl 'https://plastic.askzeta-apps.com/cards/${cardId}/tokenize?client_id=${loginToken}&client_secret=${client_secret}'
```

# GET cards?id=
** Uses end-user authentication **
Given an ID (our internal ID representing the card object in the CDE), this API returns the CHD data object

Response:
```
{
  card: { 
    pan: '1111222233334444, 
    expiration: '11/22,
    cvv: '123' 
  }
}
```

# GET cards/ID/tokenize
** Uses API Client authnentication **
Given an ID (our internal ID representing the card object in the CDE), this API returns tokens in place of the CHD.

Response:
```
{
  card: { 
    pan: 'fdajip0234324, 
    expiration: '11/22,
    cvv: 'feqpigtreopqg123' 
  }
}
```
