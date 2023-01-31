module Mutations
  class CreateTaxFiling < BaseMutation
    description 'Create a tax filing record for the current filing year'

    field :tax_filing, Types::TaxFilingType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(parent_id: nil)
      unless current_user
        return(
          OpenStruct.new(
            tax_filing: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      tax_filing =
        current_user.tax_filings.find_or_create_by(
          year: TaxFiling.current_filing_year
        )

      unless tax_filing
        return(
          OpenStruct.new(
            tax_filing: nil,
            errors: [
              error_response('tax_filing', 'could not be found or created')
            ]
          )
        )
      end

      tax_filing.update(user_touched: true)
      if tax_filing.last_data_update_at.nil? ||
           tax_filing.last_data_update_at.before?(1.hour.ago)
        tax_filing.enqueue_updates
      end

      OpenStruct.new(tax_filing: tax_filing.reload, errors: [])
    end
  end
end
