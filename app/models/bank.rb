# == Schema Information
#
# Table name: banks
#
#  id               :bigint           not null, primary key
#  city             :string
#  client_code      :string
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
class Bank < ApplicationRecord
  FEATURES = %i[physical_cards virtual_cards wires mrdc]

  def vault_client
    @vault_client ||= Vault::Client.new(context: client_code)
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
