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

    render json: {}, status: :ok
  end

  def mandrill
    record = WebhookRecord.create(source: 'mandrill', params: params)
    Webhooks::MandrillJob.perform_later(id: record.id)
  end

  def mailgun
    Webhooks::MailgunJob.perform_later(
      id: WebhookRecord.create(source: 'mailgun', params: params).id
    )
  end

  def alloy
    record = WebhookRecord.create(source: 'alloy', params: params)
    # Webhooks::AlloyJob.perform_later(id: record.id)
  end

  def sam
    record = WebhookRecord.create(source: 'sam', params: params)
    Webhooks::SamJob.perform_later(id: record.id)
  end

  def april
    record = WebhookRecord.create(source: 'april', params: params)
    Webhooks::AprilJob.perform_later(id: record.id)
  end

  def astra
    record = WebhookRecord.create(source: 'astra', params: params)
    Webhooks::AstraJob.perform_later(id: record.id)
  end
end
