module CheckDeposits
  class Resubmitter
    attr_reader :check_deposit

    def initialize(check_deposit:)
      @check_deposit = check_deposit
    end

    def reprocess
      front_path = "#{Rails.root}/front-#{check_deposit.id}.jpg"
      back_path = "#{Rails.root}/back-#{check_deposit.id}.jpg"
      front_file =
        SecureFiles::CheckImageUploader.get_object_for(
          check_deposit.front_image_file_name
        ).get(response_target: front_path)
      back_file =
        SecureFiles::CheckImageUploader.get_object_for(
          check_deposit.back_image_file_name
        ).get(response_target: back_path)

      front_response =
        Vault::Responses::TreasuryPrime.new(
          check_deposit.vault_client.file_api.client.write_connection
            .post do |req|
            req.url '/file'
            req.headers['Content-Type'] = 'image/jpeg'
            req.body = File.read(front_path)
          end
        )

      front_done = false
      if front_response.data['id']
        check_deposit.front_tp_file_id = front_response.data['id']
        front_done = true
      end

      back_response =
        Vault::Responses::TreasuryPrime.new(
          check_deposit.vault_client.file_api.client.write_connection
            .post do |req|
            req.url '/file'
            req.headers['Content-Type'] = 'image/jpeg'
            req.body = File.read(back_path)
          end
        )

      back_done = false
      if back_response.data['id']
        check_deposit.back_tp_file_id = back_response.data['id']
        back_done = true
      end

      if front_done && back_done
        check_deposit.tp_id = nil
        check_deposit.tp_error = nil
        check_deposit.no_error_notify = true
        check_deposit.save

        deposit_response = check_deposit.deposit
        if deposit_response.data['id']
          check_deposit.update(
            tp_id: deposit_response.data['id'],
            tp_status: deposit_response.data['status'],
            submitted_at: Time.now.utc
          )
          File.delete(front_path)
          File.delete(back_path)
        end
      else
        raise Exception.new("could not reprocess Check ##{check_deposit.id}")
      end
    end
  end
end
