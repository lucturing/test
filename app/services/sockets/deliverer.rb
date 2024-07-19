module Sockets
  class Deliverer
    EVENTS = {
      account_update: 'account.update',
      bill_update: 'bill.update',
      card_update: 'card.update',
      conversation_update: 'conversation.update',
      counterparty_update: 'counterparty.update',
      goal_update: 'goal.update',
      household_update: 'household.update',
      possible_tran_update: 'possibleTran.update',
      tax_filing_update: 'taxFiling.update',
      team_feature_adoption_level_update: 'team.featureAdoptionLevel.update',
      team_update: 'team.update'
    }

    attr_reader :obj, :event, :data

    def initialize(obj:, event:, data: {})
      @obj = obj
      @event = event
      @data = data
    end

    def process
      return false unless obj.present?
      unless EVENTS.values.include?(event)
        ErrorLog.create(
          escalation: ErrorLog::SRE_ESCALATION,
          data: data,
          source: obj,
          message: "Handler not implemented for event #{event}"
        )
        return false
      end

      unless handler_class
        ErrorLog.create(
          escalation: ErrorLog::SRE_ESCALATION,
          data: data,
          source: obj,
          message: "Handler not implemented for #{obj.class.name}"
        )
        return false
      end

      handler.process
    end

    def handler
      @handler ||= handler_class.new(obj: obj, event: event, data: data)
    end

    def handler_class
      @handler_class ||=
        if obj.is_a?(Bill)
          Sockets::Handlers::Bill
        elsif obj.is_a?(Goal)
          Sockets::Handlers::Goal
        elsif obj.is_a?(Account)
          Sockets::Handlers::Account
        elsif obj.is_a?(Counterparty)
          Sockets::Handlers::Counterparty
        elsif obj.is_a?(PossibleTran)
          Sockets::Handlers::PossibleTran
        elsif obj.is_a?(Team)
          Sockets::Handlers::Team
        elsif obj.is_a?(Card)
          Sockets::Handlers::Card
        elsif obj.is_a?(Conversation)
          Sockets::Handlers::Conversation
        elsif obj.is_a?(Household)
          Sockets::Handlers::Household
        elsif obj.is_a?(TaxFiling)
          Sockets::Handlers::TaxFiling
        else
          nil
        end
    end

    def process_async(at: nil)
      if at
        Sockets::DeliveryJob
          .set(wait_until: at)
          .perform_later(
            obj_id: obj.id,
            obj_type: obj.class.name,
            event: event,
            extra: extra.to_json
          )
      else
        Sockets::DeliveryJob.new(
          obj_id: obj.id,
          obj_type: obj.class.name,
          event: event,
          extra: extra.to_json
        ).perform_later
      end
    end
  end
end
