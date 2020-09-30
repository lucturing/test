module Webhooks
  class Sendgrid
    attr_reader :record, :data

    def initialize(record:)
      @record = record
      @data = OpenStruct.new(record.params)
    end

    def process
      convo ? handle_convo_email : handle_orphan_email
      record.update(processed_at: Time.now.utc)
    end

    def convo
      return @convo if @convo
      id_line = data.subject.match(/Zeta ID #\+?\d+/).to_s
      id = id_line.gsub('Zeta ID #', '').to_s.to_i
      @convo = Conversation.find_by(id: id)
    end

    def base_create_params
      {
        from: data.from,
        to: data.to,
        delivered_at: Time.now.utc,
        subject: data.subject,
        content: data.text,
        direction: 'inbound'
      }
    end

    def handle_convo_email
      log =
        CxEmail.create(
          base_create_params.merge(
            conversation_id: convo.id, root_email_id: convo.first_email&.id
          )
        )
      log.notify_zeta_of_convo_update
    end

    def handle_orphan_email
      log = CxEmail.create(base_create_params)
      log.notify_zeta_of_orphan
    end
  end
end
