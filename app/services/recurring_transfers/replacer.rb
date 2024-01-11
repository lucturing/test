module RecurringTransfers
  class Replacer
    attr_reader :original, :editor, :data, :no_notify, :errors

    def initialize(recurring_transfer:, editor:, data:, no_notify: true)
      @original = recurring_transfer
      @editor = editor
      @data = OpenStruct.new(data)
      @no_notify = no_notify
      @errors = []
    end

    def process
      (replacement_recurring_xfer&.persisted? && creator.errors.empty?)
        .tap do |success|
        if success
          RecurringTransfers::Destroyer.new(
            recurring_transfer: original.reload,
            user: editor
          ).process
        else
          @errors += creator.errors
        end
      end
    end

    def replacement_recurring_xfer
      @replacement_recurring_xfer ||= creator.create
    end

    private

    def creator
      @creator ||=
        RecurringTransfers::Creator.new(
          data: {
            amount_in_cents: data.amount_in_cents || original.amount_in_cents,
            frequency: data.frequency || original.frequency,
            day_one: data.day_one || original.day_one,
            day_two: data.day_two || original.day_two,
            from_id: data.from_id || original.from_id,
            from_type: data.from_type || original.from_type,
            to_id: data.to_id || original.to_id,
            to_type: data.to_type || original.to_type,
            starts_at:
              data.starts_at || [Date.current, original.starts_at].min.iso8601,
            creator_id: editor&.id || original.creator_id
          },
          user: editor,
          no_notify: no_notify
        )
    end
  end
end
