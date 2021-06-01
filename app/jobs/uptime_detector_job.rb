class UptimeDetectorJob < ActiveJob::Base
  queue_as :urgent

  def perform
    Vault::Client.new(context: Vault::Client::TP_MISER_KEY).get
  end
end
