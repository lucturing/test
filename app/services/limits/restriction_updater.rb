module Limits
  class RestrictionUpdater
    include ApplicationHelper
    attr_reader :limit_restriction,
                :amount_in_cents,
                :notes,
                :creator,
                :process_on,
                :errors

    def initialize(
      limit_restriction:,
      amount_in_cents:,
      notes:,
      creator:,
      process_on:
    )
      @limit_restriction = limit_restriction
      @amount_in_cents = amount_in_cents
      @notes = notes
      @creator = creator
      @process_on = process_on
      @errors = []
    end

    def limit_restriction_change
      @limit_restriction_change ||=
        LimitRestrictionChange.new(
          amount_in_cents: amount_in_cents,
          notes: notes,
          creator: creator,
          limit_restriction: limit_restriction,
          process_on: process_on
        )
    end

    def process
      validate_process_on
      validate_amount
      validate_notes
      return nil if errors.present?

      unless limit_restriction_change.save
        limit_restriction_change
          .errors
          .messages
          .map { |k, vals| @errors << { field: k.to_s, error: vals[0] } }
        return nil
      end

      if limit_restriction_change.process_on <= Date.current
        # immediately put change into effect
        Limits::LimitChangeProcessor.new(
          limit_restriction_change: limit_restriction_change
        ).process
      end
      limit_restriction.update(admin_overrider: nil, revert_on: nil)
      limit_restriction_change.reload
    end

    private

    def validate_process_on
      unless process_on.is_a?(Date) || process_on.is_a?(DateTime)
        @errors << {
          field: 'process_on',
          error: 'process_on must be a Date or DateTime'
        }
      end
    end

    def validate_amount
      unless amount_in_cents && amount_in_cents >= 0
        @errors << {
          field: 'amount_in_cents',
          error: 'must be a positive integer'
        }
      end
      max_limit =
        Limits::BankLimitFinder.amount_for(
          obj: limit_restriction.limited_object,
          limit_type: limit_restriction.limit_type,
          period: limit_restriction.period
        )
      if max_limit && max_limit < amount_in_cents
        @errors << {
          field: 'amount_in_cents',
          error:
            "#{cents_to_dollars_string(amount_in_cents)} is over the max limit of #{cents_to_dollars_string(max_limit)}"
        }
      end
    end

    def validate_notes
      unless notes && notes.length > 0
        @errors << {
          field: 'notes',
          error: 'You must supply notes as to why this change is occurring.'
        }
      end
    end
  end
end
