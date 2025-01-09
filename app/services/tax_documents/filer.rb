module TaxDocuments
  class Filer
    attr_reader :tax_document

    delegate :account, :external_id, to: :tax_document

    def initialize(tax_document:)
      @tax_document = tax_document
    end

    def process
      return false unless tax_document.external_id.present?

      tax_document.update(
        external_status: upstream_data.status
      )
    end

    def response
      @response ||= account.vault_client.tax_document_api.file(
        account_id: account.tp_id, id: external_id
      )
    end
  end
end
