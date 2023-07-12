module Paychecks
  class Creator
    include SchedulingValidations

    attr_reader :data, :creator, :errors

    def initialize(data:, creator:)
      @creator = creator
      @data = OpenStruct.new(data)
      @errors = []
    end

    def process
      unless paycheck.amount_in_cents && paycheck.amount_in_cents > 0
        @errors << {
          field: 'amount_in_cents',
          error: 'Must be a dollar amount greater than $0.'
        }
      end

      validate_schedule
      if !replacing_paycheck? && recurring_item_stream&.promoted?
        promoter = recurring_item_stream.result&.creator
        @errors << {
          field: 'recurring_stream_id',
          error:
            if promoter
              "#{promoter.first_name} already automated this paycheck. Select a different paycheck to continue."
            else
              'This paycheck has already been automated. Select a different paycheck to continue.'
            end
        }
      end

      return false unless errors.empty?
      unless paycheck.save
        paycheck
          .errors
          .messages
          .map do |attr, value|
            @errors << { field: attr.to_s, error: value.join(', ') }
          end
      end

      if errors.empty? && paycheck.persisted? && replacing_paycheck?
        if old_paycheck.present?
          Paychecks::Destroyer.new(paycheck: old_paycheck, editor: creator)
            .process
        else
          ErrorLog.create(
            message: 'Could not find paycheck to replace',
            location: "#{self.class.name}#process",
            source: account,
            data: {
              paycheck_id_to_replace: data.paycheck_id_to_replace,
              account_id: account.id,
              new_paycheck_id: paycheck.id
            }
          )
        end
      end
      recurring_item_stream.promote!(result: paycheck, promoter: creator)

      paycheck.persisted?
    end

    def replacing_paycheck?
      data.paycheck_id_to_replace.present?
    end

    def old_paycheck
      @old_paycheck ||=
        account.paychecks.find_by(id: data.paycheck_id_to_replace)
    end

    def paycheck
      @paycheck ||=
        Paycheck.new(
          creator: creator,
          account: account,
          activated_at: data.active ? Time.current : nil,
          recurring_item_stream: recurring_item_stream,
          name: data.name,
          amount_in_cents: data.amount_in_cents,
          frequency: data.frequency,
          starts_on: data.starts_on,
          owner_id: data.owner_id,
          day_one: data.day_one,
          day_two: data.day_two
        )
    end
    alias_method :obj, :paycheck

    def account
      @account ||= creator.accounts.open.find_by(id: data.account_id)
    end

    def recurring_item_stream
      return @recurring_item_stream if @recurring_item_stream
      if data.recurring_stream_id
        @recurring_item_stream =
          account.recurring_item_streams.find_by(id: data.recurring_stream_id)
      elsif replacing_paycheck?
        @recurring_item_stream = old_paycheck.recurring_item_stream
      end

      return @recurring_item_stream if @recurring_item_stream

      @recurring_item_stream =
        RecurringItemStream.create(
          flow: RecurringItemStreams::Paychecks::FLOW,
          last_date: data.starts_on,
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
  end
end
