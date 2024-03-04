r = Vault::Client.new.counterparty_api.create(payment_method: 'ach', account_number: '389910222923', routing_number: '021214891', account_type: 'checking', name_o
n_account: 'Zeta')

# This ID needs set in the ENV
r.data.id 