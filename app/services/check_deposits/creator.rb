module CheckDeposits
  class Creator
    attr_reader :front_image_file_name,
                :back_image_file_name,
                :front_image_type,
                :back_image_type,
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
      front_image_asset:,
      back_image_asset:,
      to_id:,
      to_type:,
      amount_in_cents:,
      os_name:,
      os_version:,
      user:,
      memo: ''
    )
      @front_image_file_name =
        front_image_asset['key'] || front_image_asset[:key]
      @front_image_type = front_image_asset['type'] || front_image_asset[:type]
      @back_image_file_name = back_image_asset['key'] || back_image_asset[:key]
      @back_image_type = back_image_asset['type'] || back_image_asset[:type]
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
          amount_in_cents:,
          memo:,
          to: to_obj,
          creator: user,
          os_name:,
          os_version:,
          account: depository_account,
          front_image_file_name:,
          back_image_file_name:,
          submitted_at: Time.current
        )

      @obj.completion_estimate = @obj.derived_completion_estimate
    end

    def validate_to_obj
      if to_obj.is_a?(Account) && !to_obj.enabled_feature?(:mrdc)
        @errors << {
          to_id:
            'This account is not enrolled in mobile check deposit. Please try another account.'
        }
      elsif to_obj.is_a?(Subaccount) && !to_obj.account.enabled_feature?(:mrdc)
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
          amount_in_cents:,
          process_now: false
        )

      return unless checker.errors.present?

      @errors << { amount_in_cents: checker.errors.first.values.first }
    end

    def process
      if depository_account.locked?
        @errors << {
          amount_in_cents:
            'Your account has been locked. Please contact your concierge.'
        }
      end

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

      if deposit_response.data['id']
        if deposit_response.data['status'].in?(CheckDeposit::OCR_FAILED_STATUS)
          @errors << {
            front_image:
              'Cannot read check. Please retake photo. Have steady hands, good lighting, and four check corners visible.'
          }
        end
        handle_submitted
      else
        handle_failed_submit
      end
    end

    def handle_submitted
      obj.update(
        tp_id: deposit_response.data['id'],
        tp_status: deposit_response.data['status'],
        submitted_at: Time.current
      )
      obj.update_completion_estimate
      enroll_in_ht

      CheckDeposits::Responders::StatusChangeNotifier.new(
        check_deposit: obj,
        no_failed_ocr_activity: true
      ).process
      retries = 0
      while !obj.reload.tp_status.in?(CheckDeposit::SUBMITTED_STATUSES) &&
            retries < 5
        CheckDeposits::UpdaterJob.new.perform(id: obj.id)
        retries += 1
        sleep(2)
      end
      obj
    end

    def handle_failed_submit
      obj.update(
        submitted_at: Time.current,
        tp_error: deposit_response.data['error']
      )
      @errors << { submittal: deposit_response.data['error'] }
    end

    def depositor
      @depositor ||= CheckDeposits::Depositor.new(check_deposit: obj)
    end

    def deposit_response
      @deposit_response ||= depositor.process
    end

    def enroll_in_ht
      return unless HiddenTemple::Client.online?

      HiddenTemple::CheckDeposit
        .new(check_deposit: obj)
        .create(params: depositor.deposit_params)
    end

    def depository_account
      @depository_account ||=
        if to_obj.is_a?(Subaccount)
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
        elsif to_type.in?(%w[Subaccount BillReserve])
          user.subaccounts.find_by(id: to_id)
        end
    end

    def treasury_front_upload
      @treasury_front_upload ||=
        depository_account.vault_client.file_api.create(
          file_binary:
            SecureFiles::CheckImageUploader
              .presign_client
              .get_object(
                key: front_image_file_name,
                bucket: ENV['S3_CD_BUCKET']
              )
              .body
              .read,
          content_type: 'image/jpeg'
        )
    rescue StandardError
      @errors << {
        front_image: 'encountered an error while uploading for submission'
      }
    end

    def treasury_back_upload
      @treasury_back_upload ||=
        depository_account.vault_client.file_api.create(
          file_binary:
            SecureFiles::CheckImageUploader
              .presign_client
              .get_object(
                key: back_image_file_name,
                bucket: ENV['S3_CD_BUCKET']
              )
              .body
              .read,
          content_type: 'image/jpeg'
        )
    rescue StandardError
      @errors << {
        back_image: 'encountered an error while uploading for submission'
      }
    end

    def handle_front_image
      if !treasury_front_upload.success? || !treasury_front_upload.data ||
         !treasury_front_upload.data['id'].present?
        @errors << {
          front_image: 'encountered an error while uploading for submission'
        }
      else
        @obj.front_tp_file_id = treasury_front_upload.data['id']
      end
    end

    def handle_back_image
      if !treasury_back_upload.success? || !treasury_back_upload.data ||
         !treasury_back_upload.data['id'].present?
        @errors << {
          back_image: 'encountered an error while uploading for submission'
        }
      else
        @obj.back_tp_file_id = treasury_back_upload.data['id']
      end
    end
  end
end
