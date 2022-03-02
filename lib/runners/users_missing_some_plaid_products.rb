ids = %w[
  14655
  5873
  188
  2656
  2939
  846
  11626
  1432
  7370
  9815
  16101
  7331
  2576
  5857
  7452
  48
  2678
  12107
  979
  10344
  1408
  3153
  415
  12346
  9160
  440
  563
  9287
  9210
  10783
  12685
  583
  6634
  4980
  1840
  3949
  772
  3151
  4941
  15873
  15458
  13928
  2676
  15612
  2318
  634
  3126
  9809
  5630
  11471
  9016
  1948
  4987
  11983
  9732
  33
  5693
  7510
  16
  7004
]
users = User.where(id: ids)
lcb_client =
  ::Plaid::Client.new(
    env: ENV.fetch('PLAID_ENV').to_sym,
    client_id: ENV.fetch('PLAID_CLIENT_ID'),
    secret: ENV.fetch('PLAID_SECRET')
  )
zeta_client =
  ::Plaid::Client.new(
    env: ENV.fetch('ZETA_PLAID_ENV').to_sym,
    client_id: ENV.fetch('ZETA_PLAID_CLIENT_ID'),
    secret: ENV.fetch('ZETA_PLAID_SECRET')
  )
results =
  CSV.generate do |csv|
    csv << %w[user_id supported_products]

    users.find_each do |user|
      tokens =
        user
          .counterparties
          .plaid
          .active
          .where(linked: true)
          .pluck(:plaid_access_token, :plaid_client)

      items =
        tokens
          .map do |(token, plaid_client)|
            client = plaid_client == 'lcb' ? lcb_client : zeta_client
            item = client.item.get(token)&.item || {}
            puts item
            ((item[:available_products] || []) + (item[:billed_products] || []))
              .join(',')
          end
          .join(' | ')
      csv << [user.id, items]
    end
  end
