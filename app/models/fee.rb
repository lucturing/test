class Fee
  NONE_KEY = 'none'
  OUT_OF_NETWORK_ATM_KEY = 'out_of_network_atm_fee'
  OUT_OF_NETWORK_ATM_RETURN_KEY = 'out_of_network_atm_fee_return'
  WIRE_KEY = 'wire_fee'
  WIRE_RETURN_KEY = 'wire_return'
  PREMIUM_TAXES_FEE = 'premium_taxes_fee'

  FEES = {
    wire_fee: 2000,
    out_of_network_atm_fee: 250,
    premium_taxes_fee: 4999
  }.with_indifferent_access
end
