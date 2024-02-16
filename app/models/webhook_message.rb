# == Schema Information
#
# Table name: webhook_messages
#
#  id            :bigint           not null, primary key
#  data          :jsonb            not null
#  message       :string           not null
#  processed_at  :datetime
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  api_client_id :integer          not null
#
class WebhookMessage < ApplicationRecord
  attr_accessor :skip_delivery

  after_create :enqueue_delivery

  BALANCE_UPDATE_MESSAGE = 'account.balance_update'
  TRANSACTION_UPDATE_MESSAGE = 'transactions.update'
  ASTRA_BALANCE_UPDATE_MESSAGE = 'astra.account.balance_update'

  def enqueue_delivery
    Webhooks::DeliveryJob.perform_later(id: id) unless skip_delivery
  end
end
