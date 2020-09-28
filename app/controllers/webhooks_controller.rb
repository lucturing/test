class WebhooksController < ApplicationController
  skip_before_action :verify_authenticity_token
  http_basic_authenticate_with name: ENV['TP_BASIC_UN'],
                               password: ENV['TP_BASIC_PW'],
                               only: :tp

  def plaid
    PlaidApi::WebhookHandler.new(
      record: WebhookRecord.create(source: 'plaid', params: params)
    ).process
    render json: {}, status: :ok
  end

  def tp
    record = WebhookRecord.create(source: 'tp', params: params)
    Webhooks::TreasuryPrimeJob.perform_later(id: record.id)

    render json: {}, status: :pk
  end

  def mandrill
    record = WebhookRecord.create(source: 'mandrill', params: params)
    Webhooks::MandrillJob.perform_later(id: record.id)
  end

  def sendgrid_cx
    Webhooks::SendgridJob.perform_later(
      id: WebhookRecord.create(source: 'sendgrid-cx', params: params).id
    )
  end
end
