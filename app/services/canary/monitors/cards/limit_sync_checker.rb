module Canary
  module Monitors
    module Cards
      class LimitSyncChecker
        attr_reader :card

        def initialize(card: nil)
          @card = card
        end

        def process
          return if card.present? && !card.active?
          unsynced = unsynced_limits

          if unsynced.present?
            unsynced.map(&:sync)
            unsynced = unsynced_limits
          end

          if unsynced.present?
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
          end
        end

        private

        def unsynced_limits
          if card
            LimitRestriction.unsynced.where(limited_object: card)
          else
            LimitRestriction.unsynced
          end
        end
      end
    end
  end
end
