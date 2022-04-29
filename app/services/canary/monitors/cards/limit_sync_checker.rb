module Canary
  module Monitors
    module Cards
      class LimitSyncChecker
        attr_reader :card

        def initialize(card: nil)
          @card = card
        end

        def process
          return if card&.physical?
          return if card.present? && !card.activated?

          if unsynced_limits.present?
            Escalations::Sre.notify(
              "#{unsynced_limits.count} limit restriction(s) have not propagated to TP",
              {
                unsynced_limit_restrictions:
                  unsynced_limits.map do |lr|
                    {
                      id: lr.id,
                      amount_updated_at: lr.amount_updated_at,
                      last_synced_at: lr.last_synced_at
                    }
                  end
              }
            )
            ErrorLog.create(
              data: {
                ids: unsynced_limits.pluck(:id).sort
              },
              location: self.class.name,
              message: 'Limit Restrictions have not propagated to TP'
            )
          end
        end

        private

        def unsynced_limits
          @unsynced_limits ||=
            if card.present?
              card.limit_restrictions.where(query_conditions)
            else
              LimitRestriction
                .where(query_conditions)
                .where(
                  limited_object_type: Card.name,
                  id:
                    Card
                      .virtual
                      .activated
                      .joins(:limit_restrictions)
                      .select('limit_restrictions.id')
                )
            end
        end

        def query_conditions
          @query_conditions ||= <<~SQL.squish
            amount_updated_at > last_synced_at 
            OR (amount_updated_at IS NOT NULL AND last_synced_at IS NULL)
          SQL
        end
      end
    end
  end
end
