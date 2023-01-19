module ExternalAccounts
  class NoDataAgeOutJob < ActiveJob::Base
    queue_as :low

    def perform
      eligible =
        ExternalAccount.not_deleted.where(
          created_at: 15.days.ago.beginning_of_day..15.days.ago.end_of_day,
          linked: true
        )

      eligible.find_each do |ea|
        next unless ea.bills.active.present?
        if ea.last_data_update_at.nil? || ea.next_payment_due_date.nil?
          ActivityEvent.create(
            event: Activity::ExternalAccounts::NoData::EVENT,
            user: ea.creator,
            meta: {
              id: ea.id
            }
          )
        end
      end
      Updater.enqueue_for_update
    end
  end
end
