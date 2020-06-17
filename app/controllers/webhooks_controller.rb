class WebhooksController < ApplicationController
  skip_before_action :verify_authenticity_token

  def plaid
    PlaidApi::WebhookHandler.new(
      record: WebhookRecord.create(source: 'plaid', params: params)
    ).process
    render json: {}, status: :ok
  end
end
