module Webhooks
  class Astra
    attr_reader :record, :is_job

    def initialize(record:, is_job: false)
      @record = record
      @is_job = is_job
    end

    def process
      return false unless event

      if event == 'card_updated'
        run_cards_upserter
      elsif event == 'user_intent_updated'
        run_user_intent_updater
      elsif event == 'user_updated'
        run_user_updater
      elsif event == 'transfer_created'
        run_transfer_creator
      elsif event == 'transfer_updated'
        run_transfer_updater
      elsif event == 'routine_updated'
        run_routine_updater
      end

      record.update(processed_at: Time.current)
    end

    def event
      record.params['webhook_type']
    end

    def run_transfer_updater
      transfer = AstraTransfer.find_by(astra_id: record.params['resource_id'])
      raise SafeJobRetryError if is_job && !transfer

      ::Astra::Transfers::Updater.new(astra_transfer: transfer).process
    end

    def run_transfer_creator
      ::Astra::Transfers::RoutineCreator.new(
        astra_user_id: record.params['user_id'],
        astra_resource_id: record.params['resource_id']
      ).process
    end

    def run_routine_updater
      routine = AstraRoutine.find_by(astra_id: record.params['resource_id'])
      unless routine
        record.update(notes: 'Routine not found')
        return false
      end
      ::Astra::Routines::Updater.new(routine:).process
    end

    def run_cards_upserter
      user = User.find_by(astra_id: record.params['user_id'])
      unless user
        record.update(notes: 'User not found')
        return false
      end
      ::Astra::Cards::Upserter.new(user:).process
    end

    def run_user_intent_updater
      user = User.find_by(astra_user_intent_id: record.params['user_id'])
      unless user
        record.update(notes: 'User not found')
        return false
      end
      ::Astra::UserIntents::Updater.new(user:).process
    end

    def run_user_updater
      user = User.find_by(astra_id: record.params['user_id'])
      unless user
        record.update(notes: 'User not found')
        return false
      end
      ::Astra::UserIntents::Updater.new(user:).process
    end
  end
end
