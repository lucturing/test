module Limits
  class Sync
    class SyncError < StandardError
    end
    attr_reader :limit_restriction
    delegate :limited_object, to: :limit_restriction, allow_nil: true

    def initialize(limit_restriction:)
      @limit_restriction = limit_restriction
    end

    def process(autoverify: true)
      return false unless limited_object.is_a?(Card)
      return false if limited_object.deactivated?
      if limited_object.account.closed?
        limit_restriction.last_synced_at = Time.current
        limit_restriction.save(touch: false) # ceases syncing
        return false
      end

      if update_response.success?
        limit_restriction.last_synced_at = Time.current
        limit_restriction.save(touch: false) # dont change updated_at timestamp.
        verify_sync if autoverify
      else
        ErrorLog.create(
          data: update_response.to_h,
          location: 'Limits::Sync#handle_card_update',
          message: 'Syncing a limit failed',
          source: limit_restriction
        )
        raise(
          SyncError,
          "Unable to sync limit restriction #{limit_restriction.id} to TP"
        )
      end
    end

    def update_response
      @update_response ||=
        limited_object.vault_client.card_api.update(
          id: limited_object.tp_id,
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
        {
          type: 'spend_limit',
          version: 1,
          amount: amount_in_dollars,
          interval: period,
          timezone: Banks::Zeta::DB_TZ,
          rollover_time: Banks::Zeta.todays_start_of_business.strftime('%H:%M')
        }
      ]

      if limit_restriction.restricted_mccs.present?
        @controls << {
          type: 'merchant_restriction',
          version: 1,
          restriction: 'disallow',
          mccs: limit_restriction.restricted_mccs
        }
      end
      @controls
    end

    def verify_sync
      control_data = limited_object.tp_data.card_controls
      unless control_data && control_data['controls']
        limit_restriction.enqueue_tp_sync
        return
      end

      tp_controls = control_data['controls'].map { |c| c['type'] }

      matching =
        tp_controls.sort == controls.map { |c| c[:type] || c['type'] }.sort
      limit_restriction.enqueue_tp_sync unless matching
    end

    private

    def amount_in_dollars
      '%.2f' % (limit_restriction.amount_in_cents / 100.0)
    end

    def period
      if limit_restriction.period == LimitRestriction::PERIOD_DAY
        'daily'
      elsif limit_restriction.period == LimitRestriction::PERIOD_MONTH
        'monthly'
      end
    end
  end
end
