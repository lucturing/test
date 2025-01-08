module Accounts
  class Generate1099Job < ActiveJob::Base
    queue_as :low

    def perform(id:)
      account = Account.find_by(id:)
      unless account && account.eligible_for_1099_in?(TaxFiling.current_filing_year)
        return
      end

      TaxDocuments::Generator.new(
        account:,
        year: TaxFiling.current_filing_year
      ).process
    end
  end
end
