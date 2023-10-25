module CardProducts
  class Updater
    class << self
      def add_restricted_mid_to_all(mid:)
        CardProduct
          .fbo
          .active
          .map { |cp| new(card_product: cp).add_restricted_mid(mid: mid) }
      end
    end

    attr_reader :card_product

    def initialize(card_product:)
      @card_product = card_product
    end

    def add_restricted_mid(mid:, sync: true)
      return unless mid.present?
      card_product.restricted_mids << mid.to_s
      card_product.restricted_mids.uniq!
      card_product.save
      update_source if sync
    end

    def update_source
      card_product.vault_client.card_product_api.update(
        id: card_product.external_id,
        params: {
          card_controls: {
            name: 'global_card_controls',
            controls: control_data
          }
        }
      )
      verify_count = 0
      verify_count += 1 while !sync_verified? && verify_count < 5
      if verify_count == 5
        ErrorLog.create(
          location: "#{self.class}#update_source",
          source: card_product,
          message: 'TP Sync failed for card product',
          escalation: ErrorLog::SRE_ESCALATION
        )
        return false
      else
        return true
      end
    end

    def control_data
      if card_product.restricted_mids.present?
        [
          {
            type: 'merchant_restriction',
            version: 1,
            restriction: 'disallow',
            mids: card_product.restricted_mids
          }
        ]
      else
        []
      end
    end

    def sync_verified?
      control_data = card_product.upstream_data&.card_controls
      return false unless control_data && control_data['controls']

      merchant_control =
        control_data['controls'].select do |c|
          c['type'] == 'merchant_restriction'
        end.first

      return false unless merchant_control['mids'].present?

      merchant_control['mids'].sort == card_product.restricted_mids.sort
    end
  end
end
