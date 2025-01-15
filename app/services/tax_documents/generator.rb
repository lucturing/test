module TaxDocuments
  class Generator
    attr_reader :account, :year

    def initialize(account:, year:)
      @account = account
      @year = year
    end

    def tax_document
      @tax_document ||= account.tax_documents.not_deleted.find_or_initialize_by(year:)
    end

    def process
      return false if tax_document.external_id.present?

      return unless response.success?

      tax_document.update(
        external_id: response.data.id,
        external_status: response.data.status,
        document_type: '1099',
        requested_at: Time.current
      )
    end

    def response
      @response ||= account.vault_client.tax_document_api.generate(
        account_id: account.external_id,
        year: year.to_s,
        type: '1099'
      )
    end
  end
end
