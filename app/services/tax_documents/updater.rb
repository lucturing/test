module TaxDocuments
  class Updater
    attr_reader :tax_document

    delegate :upstream_data, to: :tax_document

    def initialize(tax_document:)
      @tax_document = tax_document
    end

    def process
      return false unless tax_document.external_id.present?
      return unless upstream_data&.id&.present?

      params = {
        external_status: upstream_data.status
      }
      state_change = nil

      if tax_document.external_status != 'filed' && params[:external_status] == 'filed'
        params[:ready_at] = Time.current
        state_change = 'filed'
      elsif tax_document.external_status != 'ready_for_filing' && params[:external_status] == 'ready_for_filing'
        state_change = 'ready_for_verify'
      end

      return unless tax_document.update(params)

      if state_change == 'filed'
        Accounts::RehosterJob.perform_later(id: tax_document.id)
      elsif state_change == 'ready_for_verify'
        SystemLog.create(
          context: 'system_action',
          event: 'tax_document_ready_for_verify',
          message: 'Tax document ready for verification',
          source: tax_document.account,
          data: {
            tax_document_id: tax_document.id,
            year: tax_document.year
          }
        )
      end
    end
  end
end
