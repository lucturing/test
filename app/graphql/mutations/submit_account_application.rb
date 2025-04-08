module Mutations
  class SubmitAccountApplication < BaseMutation
    description 'Creates an account application for the logged in user'

    argument :household_id,
             ID,
             required: false,
             description: "Optional ID of the household to place account in. Defaults to the current user's oldest household"
    argument :team_name,
             String,
             required: false,
             description: 'The desired team name when the account opens.'
    argument :account_type,
             Types::Enum::AccountTypeType,
             required: false,
             description:
               'The kind of account that should be opened. Defaults to "joint"'
    argument :idempotency_key,
             ID,
             required: false,
             description: 'Idempotency key'

    field :account_application, Types::AccountApplicationType, null: true
    field :onboarding_status, String, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(
      team_name: nil,
      household_id: nil,
      account_type: ::Account::JOINT_TYPE,
      idempotency_key: nil
    )

      OpenStruct.new(
        account_application: nil,
        onboarding_status: nil,
        errors: [error_response('user',
                                'Zeta is not opening new accounts at this time. See https://www.askzeta.com for details.')]
      )
    end
  end
end

#     unless current_user
#       return(
#         OpenStruct.new(
#           account_application: nil,
#           onboarding_status: nil,
#           errors: [error_response('user', 'must be signed in')]
#         )
#       )
#     end

#     if idempotency_key
#       begin
#         IdempotencyKey.create!(key: idempotency_key, user: current_user)
#       rescue ActiveRecord::RecordNotUnique
#         return(
#         OpenStruct.new(
#           account_application: nil,
#           onboarding_status: nil,
#           errors: [error_response('idempotency_key',
#                                   'Submission is already in progress.')]
#         )
#       )
#       end
#     end

#     is_joint = account_type == Account::JOINT_TYPE
#     users =
#       if is_joint
#         [current_user, current_user.onboarding_partner]
#       else
#         [current_user]
#       end

#     kyc_model = ENV.fetch(
#       is_joint ? 'JOINT_KYC_MODEL' : 'SOLO_KYC_MODEL',
#       Alloy::Utils::ZETA_JOURNEY_V1
#     )

#     household = if household_id.present?
#                   current_user.households.find_by(id: household_id) || current_user.default_household
#                 else
#                   current_user.default_household
#                 end

#     # if this account will push the member count over the limit, return an error
#     if household.present?
#       net_new_members = users.reject do |u|
#         household.includes_member?(user: u)
#       end
#       if net_new_members.count > household.remaining_member_slots
#         return(
#           OpenStruct.new(
#             account_application: nil,
#             errors: [error_response(
#               'household',
#               'Maximum number of members reached'
#             )],
#             onboarding_status: current_user.onboarding_status
#           )
#         )
#       end
#     end

#     # Lock mutex to the household if there is one. If there isnt, lock it to the user ids.
#     mutex_key = household.present? ? "open-account.#{household.id}" : "open-account.#{users.map(&:id).join(',')}"

#     RedisMutex.with_lock(mutex_key) do
#       validator = Users::NewAccountValidator.new(
#         user: current_user,
#         household:
#       )

#       # Stop denied users from submitting applications
#       if validator.user_is_blocked?
#         log_event(
#           name: 'account-app-submission-failed',
#           source: 'Mutations::SubmitAccountApplication',
#           data: {
#             errors: [
#               error_response(
#                 'user',
#                 'unable to submit application - user has previously been denied KYC'
#               )
#             ]
#           }
#         )

#         return(
#           OpenStruct.new(
#             account_application: nil,
#             errors: [error_response('user',
#                                     'unable to submit application')],
#             onboarding_status: current_user.onboarding_status
#           )
#         )
#       end
#       # If theres already an application for this user for this account type
#       # inflight, just return it
#       account_app =
#         current_user
#         .account_applications
#         .standard
#         .where(account_type:)
#         .not_archived
#         .inflight
#         .last
#       if account_app.present?
#         log_event(
#           name: 'account-app-submission-processing',
#           source: 'Mutations::SubmitAccountApplication',
#           data: {
#             id: account_app.id,
#             errors: [
#               error_response('application', 'is already being submitted')
#             ]
#           }
#         )

#         return(
#           OpenStruct.new(
#             account_application: account_app,
#             errors: [],
#             onboarding_status: current_user.onboarding_status
#           )
#         )
#       end

#       if validator.household_at_account_max?
#         return(
#           OpenStruct.new(
#             account_application: nil,
#             errors: service_errors(validator.errors),
#             onboarding_status: current_user.onboarding_status
#           )
#         )
#       end

#       if is_joint
#         unless validator.can_open_joint_account?(other_owners: users.select do |u|
#                                                                  u.id != current_user.id
#                                                                end)
#           return(
#             OpenStruct.new(
#               account_application: nil,
#               errors: service_errors(validator.errors),
#               onboarding_status: current_user.onboarding_status
#             )
#           )
#         end
#       else
#         unless validator.can_open_individual_account?
#           return(
#             OpenStruct.new(
#               account_application: nil,
#               errors: service_errors(validator.errors),
#               onboarding_status: current_user.onboarding_status
#             )
#           )
#         end
#       end

#       person_applications = users.map do |user|
#         creator =
#           PersonApplications::Creator.new(user:, kyc_model:)
#         creator.process
#         creator.person_application
#       end

#       # if any person apps dont have a TP id, fail out
#       if person_applications.any? { |pa| pa.external_id.nil? }
#         log_event(
#           name: 'account-app-submission-failed',
#           source: 'Mutations::SubmitAccountApplication',
#           data: {
#             errors: [
#               error_response('user',
#                              'must have a person application first')
#             ]
#           }
#         )
#         return(
#           OpenStruct.new(
#             account_application: nil,
#             errors: [
#               {
#                 path: [],
#                 message:
#                   'unable to submit application - person application must be submitted first'
#               }
#             ],
#             onboarding_status: current_user.onboarding_status
#           )
#         )
#       end

#       submitter =
#         AccountApplications::Creators::Standard.new(
#           person_applications:,
#           account_type:,
#           kyc_model:,
#           new_household_id: household&.id,
#           new_team_name: team_name
#         )
#       begin
#         submitter.process
#       rescue ActiveRecord::RecordNotUnique
#         return(
#           OpenStruct.new(
#             account_application: nil,
#             onboarding_status: 'error',
#             errors: [
#               error_response(
#                 'response',
#                 'Duplicate account application submitted'
#               )
#             ]
#           )
#         )
#       end
#       account_app = submitter.account_application

#       if account_type == ::Account::INDIVIDUAL_TYPE
#         user = current_user
#         partner = nil
#       elsif current_user.created_at < current_user.onboarding_partner.created_at
#         user = current_user
#         partner = current_user.onboarding_partner
#       else
#         user = current_user.onboarding_partner
#         partner = current_user
#       end
#       if account_app&.persisted? && account_app&.in_progress?
#         # we're good
#         log_event(
#           name: 'account-app-submitted',
#           source: 'Mutations::SubmitAccountApplication',
#           data: {
#             id: account_app.id
#           }
#         )
#         user.update(
#           completed_onboarding_at: Time.current,
#           onboarding_status: User::ONBOARDING_STATUSES[:completed]
#         )
#         partner&.update(
#           completed_onboarding_at:
# current_user.onboarding_partner.completed_onboarding_at ||
#   Time.current,
#           onboarding_status: User::ONBOARDING_STATUSES[:completed]
#         )

#         return(
#           OpenStruct.new(
#             account_application: account_app,
#             errors: [],
#             onboarding_status: current_user.onboarding_status
#           )
#         )
#       end

#       # the application didnt save
#       user.update(
#         completed_onboarding_at: Time.current,
#         onboarding_status: 'error'
#       )
#       partner&.update(
#         completed_onboarding_at:
#           current_user.onboarding_partner.completed_onboarding_at ||
#             Time.current,
#         onboarding_status: 'error'
#       )
#       log_event(
#         name: 'account-app-submission-failed',
#         source: 'Mutations::SubmitAccountApplication',
#         data: {
#           errors: [error_response('response', submitter.response)]
#         }
#       )

#       OpenStruct.new(
#         account_application: nil,
#         onboarding_status: 'error',
#         errors: [error_response('response', submitter.response)]
#       )
#     end
#   end
# rescue RedisMutex::LockError
#   OpenStruct.new(
#     account_application: nil,
#     onboarding_status: current_user.onboarding_status,
#     errors: [error_response('response',
#                             'Unable to submit. Please try again.')]
#   )
