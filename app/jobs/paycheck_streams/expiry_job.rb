module PaycheckStreams
  class ExpiryJob < ActiveJob::Base
    GRACE_PERIOD = 90
    queue_as :low

    def perform(id: nil)
      if id.present?
        admin = Admin.system_account
        paycheck_stream = PaycheckStream.find_by(id:)
        SystemLog.create(
          creator: admin,
          context: 'automated_action',
          event: 'expire_paycheck_stream',
          source: paycheck_stream,
          message: 'Archiving expired paycheck stream',
          data: {
            account_id: paycheck_stream.account_id,
            paycheck_stream_id: id,
            company_external_id: paycheck_stream.company_external_id,
            name: paycheck_stream.name,
            company_name: paycheck_stream.company_name
          }
        )
        paycheck_stream.expire!(archiver: admin)
      else

        PaycheckStream
          .where(id: PaycheckStream.not_archived.select(:id))
          .or(PaycheckStream.where(id: PaycheckStream.promoted.select(:id)))
          .where('last_occurrence_at < ?', GRACE_PERIOD.days.ago)
          .pluck(:id).map do |paycheck_stream_id|
          ::PaycheckStreams::ExpiryJob.perform_later(id: paycheck_stream_id)
        end

      end
    end
  end
end
