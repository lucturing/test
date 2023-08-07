module Transactions
  module Backfills
    class ProcessedNameBackfillJob < ActiveJob::Base
      queue_as :low

      def perform(account_id: nil)
        if account_id
          account = Account.find_by(id: account_id)
          return unless account

          trans_to_run =
            account.trans.where(
              created_at: 90.days.ago.beginning_of_month..Time.current,
              processed_name: nil,
              transfer_id: nil,
              check_deposit_id: nil
            )

          return unless trans_to_run.present?
          enrichment = Transactions::Bureau.new.enrich(data: trans_to_run)

          enrichment.data.map do |t_data|
            next unless t_data && t_data.id
            to_update =
              trans_to_run.select { |tx| tx.id.to_i == t_data.id.to_i }.first
            next unless to_update
            processed_name =
              t_data.vendor_name ||
                t_data.clean_name.split(' ').map(&:capitalize).join(' ')
            to_update.update(processed_name: processed_name)
          end
        else
          Tran
            .where(
              processed_name: nil,
              created_at: 90.days.ago.beginning_of_month..Time.current
            )
            .distinct(:account_id)
            .pluck(:account_id)
            .map { |id| ProcessedNameBackfillJob.perform_later(account_id: id) }
        end
      end
    end
  end
end
