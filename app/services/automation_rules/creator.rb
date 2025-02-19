module AutomationRules
  class Creator
    include AutomationValidations

    attr_reader :automation,
                :disbursements,
                :creator,
                :automation_id_to_replace,
                :errors

    def initialize(
      automation:,
      disbursements:,
      creator:,
      automation_id_to_replace: nil
    )
      @creator = creator
      @automation = automation
      @disbursements = disbursements.map(&:to_h)
      @automation_id_to_replace = automation_id_to_replace
      @errors = []
      objectified_disbursements # hydrate state w/ lookups
    end

    def process
      unless creator.id.in?(automation.account.owners.pluck(:id))
        @errors << {
          creator_id: "Must be an owner of the automation's account"
        }
      end
      return false if errors.any?

      validate_limits
      return false if errors.any?

      if should_create_first_instance?
        # Avoid creating a future instance if we need to
        # create one for today - keeps transfer scheduled
        # section clean
        automation_rule.skip_automation_instance_creation = true
      end

      unless automation_rule.save
        automation_rule
          .errors
          .messages
          .map do |attr, value|
            @errors << { field: attr.to_s, error: value.join(', ') }
          end
      end

      objectified_disbursements.map do |disb|
        automation_rule.automation_disbursements.create(
          target: disb[:to],
          amount_in_cents: disb[:amount_in_cents],
          transfer_context:
            disb[:transfer_context] || Transfer::DEFAULT_CONTEXT,
          zeta_payee_id: disb[:zeta_payee_id],
          priority: disb[:priority]
        )
      end

      update_dependent_automations if old_automation.present?

      automation_rule.persisted?.tap do |success|
        next unless success

        # Ensure new automation has an automation instance for today
        # if both old & new autos were due to run today and hasn't yet
        if should_create_first_instance?
          AutomationInstances::Upserter.new(automation_rule:).upsert(
            date: automation.schedule_calc_including_today.date_one
          )
        end
      end
    ensure
      record_system_log
    end

    def automation_rule
      @automation_rule ||=
        AutomationRule.new(
          automation:,
          automation_cycle: AutomationRule::DEFAULT_AUTOMATION_CYCLE
        )
    end

    def old_automation
      @old_automation ||= Automation.find_by(id: automation_id_to_replace)
    end

    def should_create_first_instance?
      return true if in_utc_grey_zone? && automation.starts_on <= Date.current
      return false unless old_automation.present?
      # If old automation was due to run today and hasn't yet
      return if old_automation_last_processed_on&.today?

      # If both old & new autos are due to run today
      old_automation.schedule_calc_including_today.next_date == Date.current &&
        automation.schedule_calc_including_today.next_date == Date.current
    end

    def in_utc_grey_zone?
      nowish = creator&.now_in_timezone || Time.current
      nowish.day != Time.current.day
    end

    def old_automation_last_processed_on
      old_automation.automation_instances.sent.maximum(:process_on)
    end

    def update_dependent_automations
      old_automation.child_automations.map do |child_automation|
        original_source = child_automation.source
        replacement_source =
          automation.automation_rule_disbursements.find_by(
            target: child_automation.account
          )

        if replacement_source.blank?
          ErrorLog.create(
            message:
              'Could not find replacement source for child automation; archiving',
            location: "#{self.class.name}#process",
            source: child_automation,
            data: {
              original_source_id: original_source.id,
              original_source_type: original_source.class.name,
              original_automation_id: old_automation.id,
              replacement_automation_id: automation.id,
              child_automation_id: child_automation.id
            }
          )
          Automations::Destroyer.new(
            automation: child_automation,
            editor: creator
          ).process
        elsif old_automation.values_at(:frequency, :day_one, :day_two) !=
              automation.values_at(:frequency, :day_one, :day_two)
          SystemLog.create(
            event: 'child_automation_replaced',
            message:
              'Replacing child automation due to parent automation schedule change',
            source: child_automation,
            data: {
              original_source_id: original_source.id,
              original_source_type: original_source.class.name,
              original_automation_id: old_automation.id,
              original_schedule: {
                frequency: old_automation.frequency,
                day_one: old_automation.day_one,
                day_two: old_automation.day_two
              },
              replacement_source_id: replacement_source.id,
              replacement_source_type: replacement_source.class.name,
              replacement_automation_id: automation.id,
              replacement_schedule: {
                frequency: automation.frequency,
                day_one: automation.day_one,
                day_two: automation.day_two
              },
              child_automation_id: child_automation.id
            }
          )
          creator =
            Automations::Creator.new(
              data: {
                name: child_automation.name,
                active: child_automation.activated_at?,
                amount_in_cents: child_automation.amount_in_cents,
                disbursement_strategy: child_automation.disbursement_strategy,
                frequency: automation.frequency,
                starts_on: automation.starts_on,
                day_one: automation.day_one,
                day_two: automation.day_two,
                owner_id: child_automation.owner_id,
                account_id: child_automation.account_id,
                source_type: replacement_source.class.name,
                source_id: replacement_source.id,
                automation_id_to_replace: child_automation.id
              },
              creator: child_automation.creator
            )
          creator.process
          rule_creator =
            AutomationRules::Creator.new(
              automation: creator.automation,
              disbursements:
                child_automation.automation_rules.first.disbursements.map(&:to_creation_params),
              creator: child_automation.creator,
              automation_id_to_replace: child_automation.id
            )
          rule_creator.process
        else
          # If schedule is not changing, just update the source
          SystemLog.create(
            event: 'child_automation_source_updated',
            message:
              'Updated source for child automation on parent automation replacement',
            source: child_automation,
            data: {
              original_source_id: original_source.id,
              original_source_type: original_source.class.name,
              replacement_source_id: replacement_source.id,
              replacement_source_type: replacement_source.class.name,
              original_automation_id: old_automation.id,
              replacement_automation_id: automation.id,
              child_automation_id: child_automation.id
            }
          )
          child_automation.update(source: replacement_source)
        end
      end
    end

    def record_system_log
      SystemLog.create(
        event:
          "automation_rule.#{old_automation.present? ? 'replacement' : 'new'}",
        message: 'Automation rule created.',
        source: automation,
        data: {
          creation_params: disbursements.map(&:to_h),
          old_automation_id: old_automation&.id,
          errors:
        }
      )
    end
  end
end
