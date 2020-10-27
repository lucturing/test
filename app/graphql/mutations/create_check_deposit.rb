module Mutations
  class CreateCheckDeposit < BaseMutation
    description 'Create a check deposit'

    argument :front_image,
             ApolloUploadServer::Upload,
             required: true,
             description: 'The jpg image of the front of the check'
    argument :back_image,
             ApolloUploadServer::Upload,
             required: true,
             description: 'The jpg image of the back of the check'
    argument :to_id,
             ID,
             required: true,
             description: 'The ID of the `to` object to deposit to'
    argument :to_type,
             String,
             required: true,
             description: 'The class of the `to` object to deposit to'
    argument :amount_in_cents,
             Integer,
             required: true, description: 'The amount (in cents) of the check'
    argument :memo,
             String,
             required: false,
             description: 'Any memo you want to attach to the check deposit'
    argument :os_name,
             Types::Enum::OsType,
             required: true,
             description: 'The operating system the user is uploading from'
    argument :os_version,
             String,
             required: true,
             description:
               'The major version number of the operation system the upload is from (e.g. "12", "7", etc). Allows "unknown" as well.'

    field :check_deposit, Types::CheckDepositType, null: true
    field :errors, [Types::ErrorType], null: true

    def upload_back_image(file)
      up = SecureFiles::CheckImageUploader.new(file: file).process
      tp =
        Treasury::File.new.create(
          params: {
            content_hash: Digest::SHA1.digest(File.read(file.tempfile)),
            content_length: File.size(file.tempfile),
            content_type: file.content_type
          }
        )
      [up, tp]
    end

    def resolve(
      front_image:,
      back_image:,
      to_id:,
      to_type:,
      amount_in_cents:,
      memo: '',
      os_name:,
      os_version:
    )
      unless current_user
        return(
          OpenStruct.new(
            check_deposit: [],
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      front_uploader, front_tp_response = upload_front_image(front_image)
      if front_uploader.dig(:response, :status) != 200 ||
           !front_tp_response.data['id'].present?
        return(
          OpenStruct.new(
            check_deposit: nil,
            errors: [
              error_response(
                'front_image',
                'encountered an error while uploading.'
              )
            ]
          )
        )
      end
      back_uploader, back_tp_response = upload_back_image(back_image)

      if back_uploader.dig(:response, :status) != 200 ||
           !back_tp_response.data['id'].present?
        return(
          OpenStruct.new(
            check_deposit: [],
            errors: [
              error_response(
                'back_image',
                'encountered an error while uploading.'
              )
            ]
          )
        )
      end

      check_deposit =
        CheckDeposit.create(
          amount_in_cents: amount_in_cents,
          memo: memo,
          to: to_obj,
          creator: current_user,
          back_image_file_name: back_uploader[:file_name],
          front_image_file_name: front_uploader[:file_name],
          os_name: os_name,
          os_version: os_version,
          back_tp_file_id: back_tp_response.data['id'],
          front_tp_file_id: front_tp_response.data['id']
        )

      unless check_deposit.persisted?
        return(
          OpenStruct.new(
            check_deposit: nil, errors: model_errors(check_deposit)
          )
        )
      end

      depositer =
        Treasury::CheckDeposit.new.create(
          params: {
            account_id: check_deposit.deposit_account.tp_id,
            amount: '%2.f' % (amount_in_cents / 100),
            back_image_file_id: '',
            front_image_file_id: '',
            device: { os_name: os_name, os_version: os_version }
          }
        )

      return OpenStruct.new(check_deposit: check_deposit, errors: [])
    end
  end
end
