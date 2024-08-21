module Automations
  class Creator
    include SchedulingValidations

    attr_reader :data, :creator, :errors

    def initialize(data:, creator:)
      @creator = creator
      @data = OpenStruct.new(data)
      @errors = []
    end

    def process
      unless automation.amount_in_cents && automation.amount_in_cents > 0
        @errors << {
          field: 'amount_in_cents',
          error: 'Must be a dollar amount greater than $0.'
        }
      end

      if replacing_automation? && old_automation.source.is_a?(RecurringTransfer) && (old_automation.source.creator != creator)
        @errors << {
          field: 'amount_in_cents',
          error:
            "Only #{old_automation.source.creator&.first_name || 'your partner'} can edit this automation."
        }
        return false
      end

      validate_schedule
      if !replacing_automation? && recurring_item_stream&.promoted?
        promoter = recurring_item_stream.result&.creator
        @errors << {
          field: 'recurring_stream_id',
          error:
            if promoter
              "#{promoter.first_name} already automated this vendor. Select a different vendor to continue."
            else
              'This vendor has already been automated. Select a different vendor to continue.'
            end
        }
      end

      return false if errors.present?

      unless automation.save
        automation
          .errors
          .messages
          .map do |attr, value|
            @errors << { field: attr.to_s, error: value.join(', ') }
          end
      end

      if errors.empty? && automation.persisted?
        if !replacing_automation?
          recurring_item_stream&.promote!(result: automation, promoter: creator)
        elsif old_automation.blank?
          ErrorLog.create(
            message: 'Could not find automation to replace',
            location: "#{self.class.name}#process",
            source: account,
            data: {
              automation_id_to_replace: data.automation_id_to_replace,
              account_id: account.id,
              new_automation_id: automation.id
            }
          )
        else
          # Clean up old automation
          Automations::Destroyer.new(
            automation: old_automation,
            editor: creator,
            replacement_automation: automation
          ).process

          source_has_been_replaced =
            automation.source.present? &&
            automation.source != old_automation.source
          if source_has_been_replaced
            # just do some cleanup
            case old_automation.source
            when RecurringItemStream
              old_automation.source.unpromote!
            end
          else
            # Ensure new automation has either a replacement source
            # (ex: Recurring Transfer) or the automation's original source
            # (ex: Recurring Item Stream, Tran).
            case old_automation.source
            when RecurringTransfer
              automation.update(source: replacement_recurring_xfer_source)
            when RecurringItemStream
              automation.update(
                source: old_automation.source,
                recurring_item_stream: old_automation.source
              )
            when Tran, PaycheckStream
              automation.update(source: old_automation.source)
            when AutomationDisbursement
              # Do nothing - Chained automations are handled separately
              # in AutomationRules::Creator#update_dependent_automations
            end
          end

          if automation.source.is_a?(RecurringItemStream)
            automation.source.promote!(result: automation, promoter: creator)
          end
        end
      end

      automation.persisted?
    ensure
      record_system_log
    end

    def replacing_automation?
      data.automation_id_to_replace.present?
    end

    def old_automation
      @old_automation ||=
        account.automations.find_by(id: data.automation_id_to_replace)
    end

    def should_create_todays_instance?
      return false unless replacing_automation?
      # If we should create "yesterday" due to time zone differences
      return true if time_zone_aware_starts_on.before?(Date.current)

      # If old automation was due to run today and hasn't yet
      return if old_automation_last_processed_on&.today?

      # If both old & new autos are due to run today
      old_automation.schedule_calc_including_today.next_date == Date.current &&
        automation.schedule_calc_including_today.next_date == Date.current
    end

    def old_automation_last_processed_on
      old_automation.automation_instances.sent.maximum(:process_on)
    end

    def old_automation_buffer_date
      return nil unless old_automation.present?

      return unless old_automation_last_processed_on.present?

      old_automation_last_processed_on +
        AutomationInstances::ProcessingQualifier::BUFFER_DAYS.days
    end

    def new_starts_on
      @new_starts_on ||= begin
        min_starts_on = if replacing_automation?
                          [old_automation_buffer_date,
                           time_zone_aware_starts_on].compact.max
                        else
                          time_zone_aware_starts_on
                        end
        if min_starts_on.after?(time_zone_aware_starts_on)
          time_zone_aware_starts_on + frequency_modifier
        else
          min_starts_on
        end
      end
    end

    def time_zone_aware_starts_on
      @time_zone_aware_starts_on ||= begin
        date_in_user_tz = data.starts_on.in_time_zone(
          creator.timezone || User::DEFAULT_TIMEZONE
        )
        Date.new(
          date_in_user_tz.year,
          date_in_user_tz.month,
          date_in_user_tz.day
        )
      end
    end

    def frequency_modifier
      RecurringSchedule.modifier_for_frequency(data.frequency)
    end

    def automation
      @automation ||=
        Automation.new(
          type:,
          creator:,
          account:,
          activated_at: data.active ? Time.current : nil,
          source:,
          recurring_item_stream:,
          disbursement_strategy:
            data.disbursement_strategy || old_automation&.disbursement_strategy,
          name: data.name,
          amount_in_cents: data.amount_in_cents,
          frequency: data.frequency,
          starts_on: new_starts_on,
          owner_id: data.owner_id,
          day_one: data.day_one,
          day_two: data.day_two
        )
    end
    alias obj automation

    def account
      @account ||= creator.accounts.open.find_by(id: data.account_id)
    end

    def type
      return data.automation_type if data.automation_type.present?
      return old_automation&.type if replacing_automation?

      case data.source_type
      when RecurringItemStream.name, PaycheckStream.name
        Paycheck.name
      else
        RecurringDeposit.name
      end
    end

    def source
      @source ||=
        case data.source_type
        when PaycheckStream.name
          PaycheckStream.find_by(id: data.source_id)
        when 'RecurringTransfer'
          RecurringTransfer.find_by(id: data.source_id)
        when 'Tran'
          Tran.find_by(id: data.source_id)
        when 'RecurringItemStream'
          RecurringItemStream.find_by(id: data.source_id)
        when 'AutomationDisbursement'
          AutomationDisbursement.find_by(id: data.source_id)
        else
          if data.recurring_stream_id
            RecurringItemStream.find_by(id: data.recurring_stream_id)
          end
        end
    end

    def recurring_item_stream
      # Only retain this for backwards compatibility
      if data.source_type.in? [
        AutomationDisbursement.name,
        RecurringTransfer.name,
        Tran.name,
        PaycheckStream.name
      ]
        return
      end

      return @recurring_item_stream if @recurring_item_stream

      if data.recurring_stream_id
        @recurring_item_stream =
          account.recurring_item_streams.find_by(id: data.recurring_stream_id)
      elsif replacing_automation?
        @recurring_item_stream = old_automation.recurring_item_stream
      end

      # TODO: Re-evaluate this logic now that we don't require
      # recurring_item_stream_id for automations
      return @recurring_item_stream if @recurring_item_stream

      @recurring_item_stream =
        RecurringItemStream.create(
          flow: RecurringItemStreams::Paychecks::FLOW,
          last_date: time_zone_aware_starts_on,
          last_amount_in_cents: data.amount_in_cents,
          merchant_name: data.name,
          status: 'ACTIVE',
          category: 'paycheck',
          description: data.name,
          source: account,
          average_amount_in_cents: data.amount_in_cents,
          is_active: true,
          archived_at: Time.current,
          stream_id:
            "#{account.id}-#{data.name.parameterize}-manual-#{Time.current.to_i}"
        )
      @recurring_item_stream
    end

    def replacement_recurring_xfer_source
      unless replacing_automation? &&
             old_automation.source.is_a?(RecurringTransfer)
        return
      end

      if @replacement_recurring_xfer_source
        return @replacement_recurring_xfer_source
      end

      # Old automation's recurring transfer sources need to be destroyed
      # and replaced with one that matches new automation's schedule
      replacer =
        RecurringTransfers::Replacer.new(
          recurring_transfer: old_automation.source,
          data: {
            amount_in_cents: automation.amount_in_cents,
            frequency: automation.frequency,
            day_one: automation.day_one,
            day_two: automation.day_two,
            creator_id: automation.creator_id
          },
          editor: automation.creator,
          no_notify: true
        )
      replacer.process
      new_source = replacer.replacement_recurring_xfer
      if new_source&.persisted? && replacer.errors.empty?
        @replacement_recurring_xfer_source = new_source
      else
        @errors += replacer.errors
        ErrorLog.create(
          message: 'Could not replace Automation recurring transfer source',
          location: "#{self.class.name}#process",
          source: automation,
          data: {
            automation_id_to_replace: data.automation_id_to_replace,
            account_id: account.id,
            new_automation_id: automation.id,
            recurring_transfer_id_to_replace: data.source_id,
            new_recurring_transfer_id: new_source&.id,
            svc_errors: replacer.errors || [],
            model_errors: new_source&.errors&.messages || []
          }
        )
      end
    end

    def record_system_log
      SystemLog.create(
        event:
          "automation.create_#{replacing_automation? ? 'replacement' : 'new'}",
        message: 'Automation created.',
        source: automation.persisted? ? automation : nil,
        data: {
          creation_params: data.to_h,
          old_automation_id: old_automation&.id,
          errors:
        }
      )
    end
  end
end
