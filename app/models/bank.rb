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
class Bank < ApplicationRecord
  ASTRA_FEATURE = 'astra'
  ASTRA_DEPOSIT_FEATURE = 'astra_deposit'
  BILLPAY_ACH_FEATURE = 'billpay_ach'
  BILLPAY_AUTO_FEATURE = 'billpay_auto'
  CHECK_ISSUE_FEATURE = 'check_issue'
  MRDC_FEATURE = 'mrdc'
  PHYSICAL_CARDS_FEATURE = 'physical_cards'
  VIRTUAL_CARD_FEATURE = 'virtual_cards'
  WIRES_FEATURE = 'wires'

  FEATURES =
    [
      ASTRA_FEATURE,
      ASTRA_DEPOSIT_FEATURE,
      BILLPAY_ACH_FEATURE,
      BILLPAY_AUTO_FEATURE,
      CHECK_ISSUE_FEATURE,
      MRDC_FEATURE,
      PHYSICAL_CARDS_FEATURE,
      VIRTUAL_CARD_FEATURE,
      WIRES_FEATURE
    ].map(&:to_sym)

  has_many :accounts
  has_one :engagement_profile, as: :source

  # after_commit :update_account_feature_gates, if: :saved_change_to_features?
  scope :active, -> { where(active: true) }

  def self.default_bank
    find_by(bank_client: Vault::Client::TP_FBO_KEY)
  end

  def vault_client
    @vault_client ||= Vault::Client.new(context: bank_client)
  end

  def has_feature?(feature)
    raise Exception.new('Invalid feature') unless feature.in?(FEATURES)
    send(feature)
  end

  def active_features
    FEATURES.select { |f| send(f) }
  end

  def inactive_features
    FEATURES.select { |f| !send(f) }
  end

  def update_account_feature_gates
    changed_features.each do |f|
      Banks::FeatureGate::Updater.new(bank: self, feature: f).process
    end
  end

  private

  def saved_change_to_features?
    changed_features.any?
  end

  def changed_features
    FEATURES.select { |f| true if send("saved_change_to_#{f}?") }
  end
end
