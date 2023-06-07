module DeferredTransfers
  class Processor
    class << self
      def process_personal_account_open(account:, async: true)
        return false unless account.individual?
        DeferredTransfer
          .processable
          .where(
            trigger: 'personal_account_open',
            trigger_object: account.users.first
          )
          .map do |dt|
            dt.update(resolved_object: account)
            if async
              ProcessorJob.perform_later(id: dt.id)
            else
              new(deferred_transfer: dt).process
            end
          end
      end
    end

    attr_reader :deferred_transfer, :errors, :transfer_processor

    alias obj deferred_transfer

    def initialize(deferred_transfer:)
      @deferred_transfer = deferred_transfer
      @errors = []
    end

    def process
      validate
      if errors.any?
        obj.update(
          processed_at: Time.current,
          status: 'failed',
          error_message: errors.join(', ')
        )
      end
      transfer.save
      unless transfer.persisted?
        @errors << transfer.errors.full_messages
        obj.update(
          processed_at: Time.current,
          status: 'failed',
          error_message: errors.join(', ')
        )
        return false
      end
      begin
        transfer_processor.process
      rescue Transfers::ProcessingError
        @errors << transfer_processor.errors
        obj.update(
          processed_at: Time.current,
          status: 'failed',
          error_message: 'Transfer processing encountered an error'
        )
      end

      obj.update(status: 'processed', processed_at: Time.current)

      if obj.trigger == DeferredTransfer::PERSONAL_ACCOUNT_OPEN
        title =
          if transfer.provider == 'ach'
            "#{transfer.creator.first_name} - You're Making Money Moves"
          else
            "Woo hoo! Here we go Team #{transfer.to.team.name} 🚛"
          end
        body =
          if transfer.provider == 'ach'
            'Your first Zeta transfer is in progress 🙌.'
          else
            '💰 Your first deposit will be available in a few minutes.'
          end
        Alert.create(
          user: obj.creator,
          title: title,
          subtitle: body,
          event: 'deferred_transfer_processed',
          expires_at: 5.days.from_now,
          team: transfer.to.team
        )
      end
    end

    def transfer_processor
      @transfer_processor ||= Transfers::Processor.new(transfer: transfer)
    end

    def transfer
      @transfer ||=
        Transfer.new(
          from: obj.from,
          to: obj.resolved_object,
          creator: obj.creator,
          amount_in_cents: obj.amount_in_cents,
          process_on: Date.today,
          service: Transfer::ON_DEMAND_SERVICE,
          source: obj
        )
    end

    private

    def validate
      @errors << 'Deferred transfer is not pending' if obj.status != 'pending'
      @errors << 'Deferred transfer has expired' if obj.expired_at
      @errors << 'Deferred transfer has been processed' if obj.processed_at
      unless obj.resolved_object.present?
        @errors <<
          'Deferred transfer has no resolved object to transfer funds to'
      end
    end
  end
end
