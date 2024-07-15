# == Schema Information
#
# Table name: banks
#
#  id                                              :bigint           not null, primary key
#  active                                          :boolean          default(TRUE), not null
#  astra                                           :boolean          default(FALSE), not null
#  astra_deposit                                   :boolean          default(FALSE)
#  bank_client                                     :string
#  billpay_ach                                     :boolean          default(FALSE), not null
#  billpay_auto                                    :boolean          default(FALSE)
#  billpay_check                                   :boolean          default(FALSE), not null
#  check_issue                                     :boolean
#  city                                            :string
#  full_name                                       :string
#  generate_statements                             :boolean
#  min_day_ach_credit_limit                        :integer
#  min_day_ach_debit_limit                         :integer
#  min_day_astra_ach_credit_limit                  :integer          default(100000), not null
#  min_day_astra_ach_debit_limit                   :integer          default(100000), not null
#  min_day_automation_ach_credit_limit             :integer
#  min_day_check_issue_limit                       :integer
#  min_day_mrdc_limit                              :integer
#  min_day_physical_card_atm_withdrawal_limit      :integer          default(50000), not null
#  min_day_physical_card_limit                     :integer
#  min_day_virtual_card_limit                      :integer
#  min_day_wire_limit                              :integer
#  min_day_zeta_pay_limit                          :integer
#  min_month_ach_credit_limit                      :integer
#  min_month_ach_debit_limit                       :integer
#  min_month_astra_ach_credit_limit                :integer          default(100000), not null
#  min_month_astra_ach_debit_limit                 :integer          default(100000), not null
#  min_month_automation_ach_credit_limit           :integer
#  min_month_check_issue_limit                     :integer
#  min_month_mrdc_limit                            :integer
#  min_month_wire_limit                            :integer
#  min_month_zeta_pay_limit                        :integer
#  min_week_ach_credit_limit                       :integer
#  min_week_ach_debit_limit                        :integer
#  min_week_astra_ach_credit_limit                 :integer          default(100000), not null
#  min_week_astra_ach_debit_limit                  :integer          default(100000), not null
#  min_week_automation_ach_credit_limit            :integer
#  min_week_check_issue_limit                      :integer
#  min_week_mrdc_limit                             :integer
#  min_week_wire_limit                             :integer
#  min_week_zeta_pay_limit                         :integer
#  mrdc                                            :boolean          default(FALSE), not null
#  name                                            :string
#  physical_cards                                  :boolean          default(FALSE), not null
#  postal_code                                     :string
#  standard_day_ach_credit_limit                   :integer
#  standard_day_ach_debit_limit                    :integer
#  standard_day_astra_ach_credit_limit             :integer          default(100000), not null
#  standard_day_astra_ach_debit_limit              :integer          default(100000), not null
#  standard_day_automation_ach_credit_limit        :integer
#  standard_day_check_issue_limit                  :integer
#  standard_day_mrdc_limit                         :integer
#  standard_day_physical_card_atm_withdrawal_limit :integer          default(50000), not null
#  standard_day_physical_card_limit                :integer
#  standard_day_virtual_card_limit                 :integer
#  standard_day_wire_limit                         :integer
#  standard_day_zeta_pay_limit                     :integer
#  standard_month_ach_credit_limit                 :integer
#  standard_month_ach_debit_limit                  :integer
#  standard_month_astra_ach_credit_limit           :integer          default(100000), not null
#  standard_month_astra_ach_debit_limit            :integer          default(100000), not null
#  standard_month_automation_ach_credit_limit      :integer
#  standard_month_check_issue_limit                :integer
#  standard_month_mrdc_limit                       :integer
#  standard_month_wire_limit                       :integer
#  standard_month_zeta_pay_limit                   :integer
#  standard_week_ach_credit_limit                  :integer
#  standard_week_ach_debit_limit                   :integer
#  standard_week_astra_ach_credit_limit            :integer          default(100000), not null
#  standard_week_astra_ach_debit_limit             :integer          default(100000), not null
#  standard_week_automation_ach_credit_limit       :integer
#  standard_week_check_issue_limit                 :integer
#  standard_week_mrdc_limit                        :integer
#  standard_week_wire_limit                        :integer
#  standard_week_zeta_pay_limit                    :integer
#  state_abbr                                      :string
#  street_address_1                                :string
#  street_address_2                                :string
#  vip_day_physical_card_atm_withdrawal_limit      :integer          default(50000), not null
#  vip_day_physical_card_limit                     :integer          default(500000), not null
#  vip_day_virtual_card_limit                      :integer          default(500000), not null
#  virtual_cards                                   :boolean          default(FALSE), not null
#  wires                                           :boolean          default(FALSE), not null
#  created_at                                      :datetime         not null
#  updated_at                                      :datetime         not null
#
# Indexes
#
#  index_banks_on_active       (active)
#  index_banks_on_bank_client  (bank_client) UNIQUE
#
FactoryBot.define do
  factory :bank do
    bank_client { Vault::Client::TP_FBO_KEY }
    name { 'Zeta' }
    full_name { 'Zeta Bank' }
    street_address_1 { '123 Something St' }
    street_address_2 { 'Apt 2' }
    city { 'Somewhere' }
    state_abbr { 'Las Vegas' }
    postal_code { '11234' }
    physical_cards { true }
    virtual_cards { true }
    wires { true }
    mrdc { true }
    check_issue { true }
    standard_day_ach_credit_limit { 500_000 }
    standard_day_ach_debit_limit { 500_000 }
    standard_day_automation_ach_credit_limit { 1_000_000 }
    standard_day_mrdc_limit { 100_000_000 }
    standard_day_physical_card_limit { 2500_00 }
    standard_day_virtual_card_limit { 2500_00 }
    standard_day_wire_limit { 500_000 }
    standard_day_check_issue_limit { 50000_00 }
    standard_week_ach_credit_limit { 100_000_000 }
    standard_week_ach_debit_limit { 1_000_000 }
    standard_week_automation_ach_credit_limit { 2_000_000 }
    standard_week_mrdc_limit { 100_000_000 }
    standard_week_wire_limit { 1_000_000 }
    standard_week_check_issue_limit { 50000_00 }
    standard_month_ach_credit_limit { 100_000_000 }
    standard_month_ach_debit_limit { 2_000_000 }
    standard_month_automation_ach_credit_limit { 4_000_000 }
    standard_month_wire_limit { 2_000_000 }
    standard_month_mrdc_limit { 100_000_000 }
    standard_month_check_issue_limit { 50000_00 }
    standard_day_zeta_pay_limit { 500_00 }
    standard_week_zeta_pay_limit { 1_000_00 }
    standard_month_zeta_pay_limit { 2_000_00 }
    min_day_ach_credit_limit { 2_000_000 }
    min_day_ach_debit_limit { 2_000_000 }
    min_day_automation_ach_credit_limit { 4_000_000 }
    min_day_wire_limit { 2_500_000 }
    min_day_mrdc_limit { 100_000_000 }
    min_day_check_issue_limit { 50000_00 }
    min_week_ach_credit_limit { 4_000_000 }
    min_week_ach_debit_limit { 4_000_000 }
    min_week_automation_ach_credit_limit { 8_000_000 }
    min_week_wire_limit { 5_000_000 }
    min_week_mrdc_limit { 100_000_000 }
    min_week_check_issue_limit { 50000_00 }
    min_month_ach_credit_limit { 8_000_000 }
    min_month_ach_debit_limit { 8_000_000 }
    min_month_automation_ach_credit_limit { 16_000_000 }
    min_month_wire_limit { 10_000_000 }
    min_month_mrdc_limit { 100_000_000 }
    min_month_check_issue_limit { 50000_00 }
    min_day_physical_card_limit { 5000_00 }
    min_day_virtual_card_limit { 5000_00 }
    min_day_zeta_pay_limit { 1_000_00 }
    min_week_zeta_pay_limit { 2_000_00 }
    min_month_zeta_pay_limit { 4_000_00 }
    min_day_astra_ach_credit_limit { 100_00 }
    min_day_astra_ach_debit_limit { 100_00 }
    min_week_astra_ach_credit_limit { 500_00 }
    min_week_astra_ach_debit_limit { 500_00 }
    min_month_astra_ach_credit_limit { 1000_00 }
    min_month_astra_ach_debit_limit { 1000_00 }
    standard_day_astra_ach_credit_limit { 200_00 }
    standard_day_astra_ach_debit_limit { 200_00 }
    standard_week_astra_ach_credit_limit { 1000_00 }
    standard_week_astra_ach_debit_limit { 1000_00 }
    standard_month_astra_ach_credit_limit { 2000_00 }
    standard_month_astra_ach_debit_limit { 2000_00 }
  end
end
