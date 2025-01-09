module Users
  class Tax1099NotifierJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        user = User.find(id)
        ActivityEvent.create(
          user:,
          event: Activity::Users::TaxDocAvailable::EVENT
        )
      else
        statements =
          Statement.where(
            scope: 'tax_document',
            date: "#{TaxFiling.current_filing_year}-12-31",
            processed_notifications_at: nil
          )
        user_ids =
          AccountOwnership
          .where(account_id: statements.pluck(:account_id))
          .distinct(:user_id)
          .pluck(:user_id)
        user_ids.map { |user_id| Tax1099NotifierJob.perform_later(id: user_id) }
        statements.update_all(
          processed_notifications_at: Time.current,
          updated_at: Time.current
        )
      end
    end
  end
end
