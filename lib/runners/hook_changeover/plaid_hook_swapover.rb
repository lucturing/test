Counterparty
  .where.not(plaid_access_token: nil)
  .where(linked: true)
  .map do |cp|
    response =
      PlaidApi::Base
        .new(keyset: cp.plaid_client)
        .item_webhook_update(
          cp.plaid_access_token,
          ENV.fetch('PLAID_CALLBACK_URL')
        )
    puts response.inspect
    cp.update(plaid_webhook_id: response['item']['item_id'])
  end
