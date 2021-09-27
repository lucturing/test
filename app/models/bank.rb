# == Schema Information
#
# Table name: banks
#
#  id               :bigint           not null, primary key
#  bank_client      :string
#  billpay_ach      :boolean          default(FALSE), not null
#  billpay_check    :boolean          default(FALSE), not null
#  city             :string
#  full_name        :string
#  mrdc             :boolean          default(FALSE), not null
#  name             :string
#  physical_cards   :boolean          default(FALSE), not null
#  postal_code      :string
#  state_abbr       :string
#  street_address_1 :string
#  street_address_2 :string
#  virtual_cards    :boolean          default(FALSE), not null
#  wires            :boolean          default(FALSE), not null
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#
# Indexes
#
#  index_banks_on_bank_client  (bank_client) UNIQUE
#
class Bank < ApplicationRecord
  FEATURES = %i[
    physical_cards
    virtual_cards
    wires
    mrdc
    billpay_check
    billpay_ach
  ]

  def self.default_bank
    if ENV.fetch('MISER_ON', 'true') == 'true'
      find_by(bank_client: Vault::Client::TP_MISER_KEY)
    else
      find_by(bank_client: Vault::Client::TP_FBO_KEY)
    end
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
end
