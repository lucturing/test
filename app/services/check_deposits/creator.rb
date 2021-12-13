module CheckDeposits
  class Creator
    attr_reader :front_image,
                :back_image,
                :to_id,
                :to_type,
                :amount_in_cents,
                :memo,
                :os_name,
                :os_version,
                :errors,
                :user,
                :obj

    def initialize(
      front_image:,
      back_image:,
      to_id:,
      to_type:,
      amount_in_cents:,
      memo: '',
      os_name:,
      os_version:,
      user:
    )
      @front_image = front_image
      @back_image = back_image
      @to_id = to_id
      @to_type = to_type
      @amount_in_cents = amount_in_cents
      @memo = memo
      @os_name = os_name
      @os_version = os_version
      @user = user
      @errors = []
      build
      validate_to_obj
      validate_limit
    end

    def build
      @obj =
        CheckDeposit.new(
          amount_in_cents: amount_in_cents,
          memo: memo,
          to: to_obj,
          creator: user,
          os_name: os_name,
          os_version: os_version,
          account: depository_account
        )
    end

    def validate_to_obj
      if to_obj.is_a?(Account) && !to_obj.has_ability?(:mrdc)
        @errors << {
          to_id:
            'This account is not enrolled in mobile check deposit. Please try another account.'
        }
      elsif to_obj.is_a?(Subaccount) && !to_obj.account.has_ability?(:mrdc)
        @errors << {
          to_id:
            "This goal's account is not enrolled in mobile check deposit. Please try another account."
        }
      end
    end

    def validate_limit
      if amount_in_cents <= 0
        @errors << { amount_in_cents: 'The amount of a check cannot be $0' }
        return
      end

      unless depository_account
        @errors << {
          amount_in_cents:
            'The depository account could not be located to deposit to.'
        }
        return
      end

      checker =
        Limits::Checker.new(
          from: depository_account,
          limit_type: 'mrdc',
          date: Date.current,
          amount_in_cents: amount_in_cents
        )

      if checker.errors.present?
        @errors << { amount_in_cents: checker.errors.first.values.first }
      end
    end

    def process
      return if errors.present?

      handle_front_image
      return if errors.present?

      handle_back_image
      return if errors.present?

      obj.save
      unless obj.persisted?
        return(
          obj.errors.messages.map { |k, vals| @errors << { k.to_s => vals[0] } }
        )
      end

      submission_response.data['id'] ? handle_submitted : handle_failed_submit
    end

    def handle_submitted
      obj.update(
        tp_id: submission_response.data['id'],
        tp_status: submission_response.data['status'],
        submitted_at: Time.current
      )
      obj.update_completion_estimate
      enroll_in_ht
      notify_partner
      CheckDeposits::UpdaterJob.perform_later(
        id: obj.id,
        retry_until_submitted: true
      )
    end

    def handle_failed_submit
      obj.update(
        submitted_at: Time.current,
        tp_error: submission_response.data['error']
      )
      @errors << { submittal: submission_response.data['error'] }
    end

    def submission_response
      @submission_response ||= obj.deposit
    end

    def notify_partner
      if user.partner
        ActivityEvent.create(
          user: user.partner,
          event: Activity::CheckDeposits::PartnerSubmitted::EVENT,
          meta: {
            id: obj.id
          }
        )
      end
    end

    def enroll_in_ht
      if HiddenTemple::Client.online?
        HiddenTemple::CheckDeposit
          .new(check_deposit: obj)
          .create(params: obj.deposit_params)
      end
    end

    def depository_account
      @depository_account ||=
        if to_obj.is_a?(Goal)
          to_obj.account
        elsif to_obj.is_a?(Account)
          to_obj
        end
    end

    def to_obj
      @to_obj ||=
        if to_type == 'Account'
          user.accounts.find_by(id: to_id)
        elsif to_type == 'Goal'
          user.goals.find_by(id: to_id)
        elsif to_type == 'Subaccount'
          user.subaccounts.find_b(id: to_id)
        else
          nil
        end
    end

    def secure_front_uploader
      @secure_front_uploader ||=
        SecureFiles::CheckImageUploader.new(file: front_image)
    end

    def secure_back_uploader
      @secure_back_uploader ||=
        SecureFiles::CheckImageUploader.new(file: back_image)
    end

    def treasury_front_upload
      @treasury_front_upload ||=
        depository_account.vault_client.file_api.create(
          file: front_image,
          content_type: 'image/jpeg'
        )
    end

    def treasury_back_upload
      @treasury_back_upload ||=
        depository_account.vault_client.file_api.create(
          file: back_image,
          content_type: 'image/jpeg'
        )
    end

    def handle_front_image
      secure_result = secure_front_uploader.process
      if !secure_result[:response]
        @errors << {
          front_image: 'encountered an error while uploading for secure storage'
        }
        return
      else
        @obj.front_image_file_name = secure_front_uploader.file_name
      end

      if !treasury_front_upload.data ||
           !treasury_front_upload.data['id'].present?
        @errors << {
          front_image: 'encountered an error while uploading for submission'
        }
      else
        @obj.front_tp_file_id = treasury_front_upload.data['id']
      end
    end

    def handle_back_image
      secure_result = secure_back_uploader.process
      if !secure_result[:response]
        @errors << {
          back_image: 'encountered an error while uploading for secure storage'
        }
        return
      else
        @obj.back_image_file_name = secure_back_uploader.file_name
      end

      if !treasury_back_upload.data || !treasury_back_upload.data['id'].present?
        @errors << {
          back_image: 'encountered an error while uploading for submission'
        }
      else
        @obj.back_tp_file_id = treasury_back_upload.data['id']
      end
    end
  end
end
