module ChangeRequests
  class Applier
    attr_reader :request, :approved_by
    delegate :apply_to,
             :legal_address,
             :mailing_address,
             :profile,
             :user,
             to: :request

    def initialize(request:, approved_by: ::Admin.system_account)
      @request = request
      @approved_by = approved_by
    end

    def process
      system_log #instantiate new record w/correct info prior to change

      if apply_to.include?(::InfoChangeRequest::LEGAL)
        return false unless legal_address.usable?

        profile.assign_attributes(
          street_address_1: legal_address.street_line_1,
          street_address_2: legal_address.street_line_2,
          city: legal_address.city,
          state: legal_address.state,
          zipcode: legal_address.postal_code
        )
      end

      if apply_to.include?(::InfoChangeRequest::MAILING)
        return false unless mailing_address.usable?

        profile.assign_attributes(
          mailing_street_address_1: mailing_address.street_line_1,
          mailing_street_address_2: mailing_address.street_line_2,
          mailing_city: mailing_address.city,
          mailing_state: mailing_address.state,
          mailing_zipcode: mailing_address.postal_code
        )
      end

      if profile.save
        system_log.save
        request.mark_complete(
          status: ::InfoChangeRequest.statuses[:approved],
          completed_by: approved_by
        )
        request.send_change_applied_email
      end
    end

    def system_log
      @system_log ||=
        SystemLog.new(
          context: 'admin_action',
          event: 'admin_change_request_applied',
          message: "Change request for #{apply_to.to_sentence} applied",
          source: user,
          data: request.change_summary,
          creator: approved_by
        )
    end
  end
end
