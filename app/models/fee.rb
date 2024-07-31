class Fee
  NONE_KEY = 'none'

  # Service Fees
  ASTRA_ACH_CREDIT_FEE_KEY = 'astra_ach_credit_fee_percent'
  ASTRA_ACH_CREDIT_FEE_RETURN_KEY = 'astra_ach_credit_fee_percent_return'
  CARD_REPLACEMENT_KEY = 'card_replacement_fee'
  CARD_REPLACEMENT_RETURN_KEY = 'card_replacement_fee_return'
  CHECK_ISSUE_KEY = 'check_issue_fee'
  CHECK_ISSUE_RETURN_KEY = "#{CHECK_ISSUE_KEY}_return"
  PREMIUM_TAXES_FEE = 'premium_taxes_fee'
  WIRE_KEY = 'wire_fee'
  WIRE_RETURN_KEY = 'wire_return'

  # ATM Fees
  FOREIGN_OUT_OF_NETWORK_ATM_KEY = 'foreign_out_of_network_atm_fee'
  FOREIGN_OUT_OF_NETWORK_ATM_RETURN_KEY =
    "#{FOREIGN_OUT_OF_NETWORK_ATM_KEY}_return"
  OUT_OF_NETWORK_ATM_KEY = 'out_of_network_atm_fee'
  OUT_OF_NETWORK_ATM_RETURN_KEY = "#{OUT_OF_NETWORK_ATM_KEY}_return"
  ATM_FEE_CREDIT_KEY = 'atm_fee_credit'

  # Transaction Fees
  FOREIGN_TRANSACTION_KEY = 'foreign_transaction_fee_percent'
  FOREIGN_TRANSACTION_RETURN_KEY = "#{FOREIGN_TRANSACTION_KEY}_return"

  SUBSCRIPTION_INVOICE_FEE_KEY = 'premium_fee'
  SUBSCRIPTION_INVOICE_FEE_RETURN_KEY = 'premium_fee_return'

  # These fees will have TXes assigned to the user as the TX owner
  USER_ATTRIBUTABLE_FEES = [
    CARD_REPLACEMENT_KEY,
    CHECK_ISSUE_KEY,
    WIRE_KEY
  ].freeze

  FEES = {
    # Service Fees
    astra_ach_credit_fee_percent: 0.0175,
    card_replacement_fee: 500,
    check_issue_fee: 200,
    premium_taxes_fee: 2000,
    wire_fee: 2000,
    # ATM Fees
    foreign_out_of_network_atm_fee: 250,
    out_of_network_atm_fee: 250,
    # Transaction Fees
    foreign_transaction_fee_percent: 0.0275
  }.with_indifferent_access

  CREDIT_CODES = {
    atm_fee_credit: ATM_FEE_CREDIT_KEY
  }.with_indifferent_access
end
