class Fee
  NONE_KEY = 'none'
  OUT_OF_NETWORK_ATM_KEY = 'out_of_network_atm_fee'
  WIRE_KEY = 'wire_fee'

  FEES = { wire_fee: 2000, out_of_network_atm_fee: 250 }.with_indifferent_access
end
