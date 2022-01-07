module ProductTests
  class EventTracker
    attr_reader :product_test_name, :event, :user, :interaction, :data

    def initialize(
      product_test_name: nil,
      event:,
      user:,
      interaction: nil,
      data: {}
    )
      @product_test_name = product_test_name
      @event = event
      @user = user
      @interaction = interaction
      @data = data
    end

    def process
      if product_test_name.present?
        return false if assignment.blank?

        event_record =
          assignment&.product_test_events&.create(
            product_test: test,
            participant: assignment.participant,
            variant: assignment.variant,
            event: event,
            interaction: interaction,
            data: data
          )
        if event_record&.persisted?
          true
        else
          ErrorLog.create(
            message: 'Could not record Product Test Event',
            location: "#{self.class.name}#process",
            data: {
              user_id: user.id,
              data: data,
              product_test_name: product_test_name,
              errors: event_record&.errors&.full_messages&.to_sentence
            }
          )
          false
        end
      else
        return false if all_assignments.blank?

        all_assignments.each do |a|
          event_record =
            a.product_test_events&.create(
              product_test: a.product_test,
              participant: a.participant,
              variant: a.variant,
              event: event,
              interaction: interaction,
              data: data
            )
          if event_record&.persisted?
            true
          else
            ErrorLog.create(
              message: 'Could not record Product Test Event',
              location: "#{self.class.name}#process",
              data: {
                user_id: user.id,
                data: data,
                product_test_name: a.name,
                errors: event_record&.errors&.full_messages&.to_sentence
              }
            )
            false
          end
        end
      end
    end

    private

    def all_assignments
      @all_assignments ||= user.active_product_tests
    end

    def assignment
      return if test.blank?

      @assignment ||=
        case test.scope
        when 'account'
          test.product_test_assignments.find_by(participant: user.accounts)
        when 'user'
          test.product_test_assignments.find_by(participant: user)
        end
    end

    def test
      @test ||= ProductTest.find_by(name: product_test_name)
    end
  end
end
