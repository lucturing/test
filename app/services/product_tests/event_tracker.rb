module ProductTests
  class EventTracker
    attr_reader :product_test_name, :event, :user, :interaction, :data

    def initialize(
      product_test_name:,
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
    end

    private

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
