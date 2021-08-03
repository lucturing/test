# == Schema Information
#
# Table name: external_keys
#
#  id             :bigint           not null, primary key
#  client         :string           not null
#  deactivated_at :datetime
#  scope          :string           not null
#  source_type    :string           not null
#  token          :string           not null
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  source_id      :integer          not null
#
# Indexes
#
#  ext_keys_source_and_scope                (source_id,source_type,client,scope) UNIQUE
#  index_external_keys_on_client_and_scope  (client,scope)
#  index_external_keys_on_deactivated_at    (deactivated_at)
#  index_external_keys_on_token             (token)
#
class ExternalKey < ApplicationRecord
  DEFAULT_SCOPE = 'tp'

  belongs_to :source, polymorphic: true

  scope :active, -> { where(deactivated_at: nil) }
  scope :inactive, -> { where(deactivated_at: nil) }
  scope :fbo, -> { where(client: Vault::Client::TP_FBO_KEY) }
  scope :miser, -> { where(client: Vault::Client::TP_MISER_KEY) }
  scope :tp, -> { where(scope: DEFAULT_SCOPE) }

  validates :scope, inclusion: [DEFAULT_SCOPE]
  validates :client,
            inclusion: [Vault::Client::TP_FBO_KEY, Vault::Client::TP_MISER_KEY]
  validates_presence_of :client, :scope, :token, :source_id, :source_type

  def self.for_account(account)
    active.where(client: account.bank_client).first
  end
end
