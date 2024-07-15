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
require 'rails_helper'

RSpec.describe Bank, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"

  # describe 'on feature enabled/disabled' do
  #   let!(:bank) { create :bank, mrdc: false }
  #   let(:accounts) do
  #     create_list :account,
  #                 3,
  #                 enabled_bank_features: %w[physical_cards, virtual_cards]
  #   end

  #   it 'updates accounts' do
  #     expect { bank.update!(mrdc: true) }.to(
  #       change { accounts.map(&:reload).pluck(:enabled_bank_features) }
  #         .from(Array.new(3).map { %w[physical_cards, virtual_cards] })
  #         .to(Array.new(3).map { %w[physical_cards, virtual_cards mrdc] })
  #     )
  #   end
  # end
end
