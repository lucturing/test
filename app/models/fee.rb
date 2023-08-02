class Fee
  NONE_KEY = 'none'

  # Service Fees
  WIRE_KEY = 'wire_fee'
  WIRE_RETURN_KEY = 'wire_return'
  PREMIUM_TAXES_FEE = 'premium_taxes_fee'
  CHECK_ISSUE_KEY = 'check_issue_fee'
  CHECK_ISSUE_RETURN_KEY = "#{CHECK_ISSUE_KEY}_return"

  # ATM Fees
  FOREIGN_OUT_OF_NETWORK_ATM_KEY = 'foreign_out_of_network_atm_fee'
  FOREIGN_OUT_OF_NETWORK_ATM_RETURN_KEY =
    "#{FOREIGN_OUT_OF_NETWORK_ATM_KEY}_return"
  OUT_OF_NETWORK_ATM_KEY = 'out_of_network_atm_fee'
  OUT_OF_NETWORK_ATM_RETURN_KEY = "#{OUT_OF_NETWORK_ATM_KEY}_return"

  # Transaction Fees
  FOREIGN_TRANSACTION_KEY = 'foreign_transaction_fee_percent'
  FOREIGN_TRANSACTION_RETURN_KEY = "#{FOREIGN_TRANSACTION_KEY}_return"

  SUBSCRIPTION_INVOICE_FEE_KEY = 'premium_fee'
  SUBSCRIPTION_INVOICE_FEE_RETURN_KEY = 'premium_fee_return'

  FEES = {
    # Service Fees
    wire_fee: 2000,
    premium_taxes_fee: 2000,
    check_issue_fee: 300,
    # ATM Fees
    foreign_out_of_network_atm_fee: 250,
    out_of_network_atm_fee: 250,
    # Transaction Fees
    foreign_transaction_fee_percent: 0.0275
  }.with_indifferent_access
end
