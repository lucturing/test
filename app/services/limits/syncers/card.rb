module Limits
  module Syncers
    class Card
      include ApplicationHelper
      attr_reader :card

      def initialize(card:)
        @card = card
      end

      def process(autoverify: true)
        if card.deactivated? || card.account.status != 'open' ||
             card.account.locked?
          return false
        end
        if card.account.closed?
          card.limit_restrictions.map do |lr|
            lr.last_synced_at = Time.current
            lr.save(touch: false) # ceases syncing
          end
          return false
        end

        if update_response.success?
          card.limit_restrictions.map do |lr|
            lr.last_synced_at = Time.current
            lr.save(touch: false) # dont change updated_at timestamp.
          end
          verify_sync if autoverify
        else
          ErrorLog.create(
            data: update_response.to_h,
            location: 'Limits::Sync#handle_card_update',
            message: 'Syncing a limit failed',
            source: card
          )
          raise(
            Limits::Sync::SyncError,
            "Unable to sync limit restrictions for card #{card.id} to TP"
          )
        end
      end

      def update_response
        @update_response ||=
          card.vault_client.card_api.update(
            id: card.tp_id,
            params: {
              card_controls: {
                name: 'daily_spending_limit',
                controls: controls
              }
            }
          )
      end

      def controls
        return @controls if @controls

        @controls = [
          daily_spend_control,
          monthly_spend_control,
          mcc_controls,
          atm_withdrawal_control
        ].compact
      end

      def atm_withdrawal_control
        lr =
          card.limit_restrictions.find_by(
            limit_type: LimitRestriction::PHYSICAL_CARD_ATM_WITHDRAWAL_KEY,
            period: LimitRestriction::PERIOD_DAY
          )
        {
          type: 'withdrawal_limit',
          version: 1,
          interval: 'daily',
          amount:
            if lr.present?
              cents_to_dollars(lr.amount_in_cents, no_commas: true)
            else
              '500.00'
            end,
          timezone: Banks::Zeta::DB_TZ,
          rollover_time: Banks::Zeta.todays_start_of_business.strftime('%H:%M')
        }
      end

      def daily_spend_control
        lr =
          card.limit_restrictions.find_by(
            limit_type: card.limit_type,
            period: LimitRestriction::PERIOD_DAY
          )
        {
          type: 'spend_limit',
          version: 1,
          amount: cents_to_dollars(lr.amount_in_cents, no_commas: true),
          interval: 'daily',
          timezone: Banks::Zeta::DB_TZ,
          rollover_time: Banks::Zeta.todays_start_of_business.strftime('%H:%M')
        }
      end

      def monthly_spend_control
        lr =
          card.limit_restrictions.find_by(
            limit_type: card.limit_type,
            period: LimitRestriction::PERIOD_MONTH
          )
        return nil unless lr
        {
          type: 'spend_limit',
          version: 1,
          amount: cents_to_dollars(lr.amount_in_cents, no_commas: true),
          interval: 'monthly',
          timezone: Banks::Zeta::DB_TZ,
          rollover_time: Banks::Zeta.todays_start_of_business.strftime('%H:%M')
        }
      end

      def mcc_controls
        mccs =
          card.limit_restrictions.pluck(:restricted_mccs).flatten.uniq.compact
        return nil unless mccs.present?
        {
          type: 'merchant_restriction',
          version: 1,
          restriction: 'disallow',
          mccs: mccs
        }
      end

      def verify_sync
        control_data = card.tp_data.card_controls
        unless control_data && control_data['controls']
          card.limit_restrictions.first.enqueue_tp_sync
          return
        end

        tp_controls = control_data['controls'].map { |c| c['type'] }

        matching =
          tp_controls.sort == controls.map { |c| c[:type] || c['type'] }.sort
        card.limit_restrictions.first.enqueue_tp_sync unless matching
      end
    end
  end
end
