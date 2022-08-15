module Transactions
  class DdFlagRerunJob < ActiveJob::Base
    queue_as :low

    def perform(account_id:)
      account = Account.find_by(id: account_id)
      return unless account

      trans_to_run =
        account.trans.credit.where(transfer_id: nil, check_deposit_id: nil)

      return unless trans_to_run.present?
      enrichment = Transactions::Bureau.new.enrich(data: trans_to_run)

      enrichment.data.map do |t_data|
        next unless t_data && t_data.id
        to_update =
          trans_to_run.select { |tx| tx.id.to_i == t_data.id.to_i }.first
        next unless to_update

        to_update.update(direct_deposit: t_data.dd_payroll)
      end
    end
  end
end
