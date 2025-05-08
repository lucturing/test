class Admin::MailController < AdminController
  before_action :require_admin
  layout 'mailer', except: :index

  def index; end

  def preview
    user =
      OpenStruct.new(
        User
          .new(first_name: 'Kevin', email: 'test@test.com')
          .attributes
          .merge(
            referral_share_link:
              'https://askzeta.com/a/user-referral-link-thats-fake'
          )
      )
    obj =
      if params[:t] == 'trial_end_reminder'
        ZetaPlusMailer.trial_end_reminder(
          user: OpenStruct.new(first_name: 'Noodle', email: 'email@email.com'),
          subscription:
            OpenStruct.new(
              billing_account:
                OpenStruct.new(team: OpenStruct.new(name: 'Woozles')),
              first_billing_date: Date.current,
              teams: [OpenStruct.new(individual?: false, name: 'Woozles')],
              subscription_plan:
                OpenStruct.new(
                  name: 'Automation+',
                  amount_in_cents: 10_00,
                  frequency: 'monthly',
                  humanized_trial_period: '30-day'
                )
            )
        )
      elsif params[:t] == 'july_2024_atm_update'
        AccountMailer.july_2024_atm_update(user:)
      elsif params[:t] == 'august_2024_mastercard_abu_update'
        AccountMailer.august_2024_mastercard_abu_update(user:)
      elsif params[:t] == 'unfunded_account_closure_warning'
        AccountMailer.unfunded_account_closure_warning(
          user:,
          account: OpenStruct.new(team: OpenStruct.new(name: 'Woozles'))
        )
      elsif params[:t] == 'april-secure-link'
        TaxesMailer.secure_link(
          user:
            OpenStruct.new(
              User
                .new(first_name: 'Kevin', email: 'test@test.com')
                .attributes
                .merge(
                  referral_share_link:
                    'https://askzeta.com/a/user-referral-link-thats-fake',
                  april_auth_token: 'abc123'
                )
            )
        )
      elsif params[:t] == 'subscription_nsf_canceled'
        SubscriptionMailer.nsf_canceled(
          user: OpenStruct.new(email: 'test@askzeta.com'),
          subscription: OpenStruct.new(yearly?: false)
        )
      elsif params[:t] == 'invoice_past_due'
        SubscriptionMailer.invoice_past_due(
          user: OpenStruct.new(email: 'test@askzeta.com'),
          invoice:
            OpenStruct.new(
              subscription: OpenStruct.new(yearly?: false),
              amount_in_cents: 999,
              account: OpenStruct.new(team: OpenStruct.new(name: 'Woozles'))
            )
        )
      elsif params[:t] == 'companion_added'
        CompanionMailer.companion_added(
          user:,
          account: Account.new(team: Team.new(name: 'Woozles')),
          companion:
            Companion.new(
              first_name: 'Raisin',
              last_name: 'Bran',
              host_user: User.new(first_name: 'Kevin')
            )
        )
      elsif params[:t] == 'companion_card_issued'
        CompanionMailer.card_issued(
          user:,
          account: Account.new(team: Team.new(name: 'Woozles')),
          companion:
            Companion.new(
              first_name: 'Raisin',
              last_name: 'Bran',
              mailing_street_address_1: '123 Fake St',
              mailing_city: 'Faketown',
              mailing_state: 'CA',
              mailing_zipcode: '12345',
              host_user: User.new(first_name: 'Kevin')
            )
        )
      elsif params[:t] == 'companion_card_added_to_wallet'
        CompanionMailer.card_added_to_wallet(
          user:,
          card: Card.new(last_four: '1234'),
          digital_wallet_token:
            DigitalWalletToken.new(
              token_requestor_name: 'Apple Pay',
              status: 'active',
              external_updated_at: Time.current
            )
        )
      elsif params[:t] == 'invited'
        InvitationMailer.invited(
          Invitation.new(
            sender: User.new(first_name: 'Kevin'),
            email: 'test@test.com',
            claim_token: 'abc123'
          )
        )
      elsif params[:t] == 'invite_reminder'
        InvitationMailer.reminder(
          Invitation.new(sender: User.new(first_name: 'Kevin')),
          email: 'test@test.com'
        )
      elsif params[:t] == 'bank_holiday'
        BankHolidayMailer.bank_holiday(
          OpenStruct.new(first_name: 'Noodle', email: 'noodle@askzeta.com'),
          date: Date.current
        )
      elsif params[:t] == 'user_tx_download'
        UserReportMailer.user_tx_download(
          account: OpenStruct.new(team: OpenStruct.new(name: 'Manimals')),
          report:
            OpenStruct.new(
              requester: user,
              start_date: Time.current.beginning_of_month,
              end_date: Time.current.end_of_month,
              secure_url: 'https://askzeta.com'
            )
        )
      elsif params[:t] == 'automation_plan_changes'
        AutomationPlusMailer.plan_changes(
          user:
            OpenStruct.new(
              first_name: 'Noodle',
              email: 'noodle@askzeta.com',
              households: [
                OpenStruct.new(
                  subscriptions:
                    OpenStruct.new(
                      active: [
                        OpenStruct.new(
                          amount_in_cents:
                            params[:transition_copy] === 'true' ? 499 : 8188,
                          active?: true
                        )
                      ]
                    )
                )
              ]
            )
        )
      elsif params[:t] == 'payday_failed'
        AutomationPlusMailer.automation_instance_failed(
          user:
            OpenStruct.new(first_name: 'Noodle', email: 'noodle@askzeta.com'),
          automation_instance:
            OpenStruct.new(
              id: 1,
              process_on: Date.current,
              amount_in_cents: 125_000,
              automation:
                OpenStruct.new(
                  recurring_item_stream:
                    OpenStruct.new(merchant_name: 'WALM PPD'),
                  name: 'Walmart'
                ),
              matching_trans_with_low_amount:
                if params[:nsf] == 'true'
                  OpenStruct.new('exists?' => true)
                else
                  Tran.none
                end,
              transaction_detection_range:
                AutomationInstance.new(process_on: Date.today)
                  .transaction_detection_range
            )
        )
      elsif params[:t] == 'payday_delayed'
        AutomationPlusMailer.automation_instance_delayed(
          user:
            OpenStruct.new(first_name: 'Noodle', email: 'noodle@askzeta.com'),
          automation_instance:
            OpenStruct.new(
              id: 1,
              process_on: Date.current,
              amount_in_cents: 125_000,
              automation:
              OpenStruct.new(
                id: 1,
                recurring_item_stream:
                OpenStruct.new(merchant_name: 'WALM PPD'),
                name: 'Walmart',
                paycheck?: params['automation_type'] == 'paycheck'
              ),
              matching_trans_with_low_amount:
                if params[:nsf] == 'true'
                  OpenStruct.new('exists?' => true,
                                 first: OpenStruct.new(id: 1234))
                else
                  Tran.none
                end,
              transaction_detection_range:
                AutomationInstance.new(process_on: Date.today)
                  .transaction_detection_range
            )
        )
      elsif params[:t] == 'zeta_pay_received'
        ZetaPayMailer.received(
          payee:
            OpenStruct.new(
              first_name: 'Fronk',
              email: 'test@askzeta.com',
              referral_share_link:
                'https://askzeta.com/a/user-referral-link-thats-fake'
            ),
          payer: OpenStruct.new(first_name: 'Bob', name: 'Bob Villa'),
          transaction:
            OpenStruct.new(
              amount_in_cents: 1575,
              occurred_at: Time.current,
              transfer: OpenStruct.new(notes: 'These are some notes.')
            )
        )
      elsif params[:t] == 'payday_succeeded'
        AutomationPlusMailer.automation_instance_succeeded(
          user:
            OpenStruct.new(first_name: 'Noodle', email: 'noodle@askzeta.com'),
          automation_instance:
            OpenStruct.new(
              id: 1,
              process_on: Date.current,
              amount_in_cents: 125_000,
              automation:
                OpenStruct.new(
                  recurring_item_stream:
                    OpenStruct.new(merchant_name: 'WALM PPD'),
                  name: "Marcia's automation",
                  amount_in_cents: 125_000
                )
            ),
          disbursements: [
            OpenStruct.new(
              to_type: 'Account',
              name: 'Bobboroni',
              amount_in_cents: 10_00,
              transfer: OpenStruct.new(status: 'sent'),
              icon_url:
                'https://d142whjg6dsdg2.cloudfront.net/emoji/checkmark-error-circle.png'
            ),
            OpenStruct.new(
              to_id: 1,
              to_type: 'Counterparty',
              name: 'Bank o Banks',
              amount_in_cents: 3_00,
              transfer: OpenStruct.new(status: 'error'),
              icon_url:
                'https://d142whjg6dsdg2.cloudfront.net/emoji/checkmark-yellow-circle.png'
            ),
            OpenStruct.new(
              to_id: 1,
              to_type: 'Goal',
              name: 'Featherbed',
              amount_in_cents: 20_00,
              transfer: OpenStruct.new(status: 'sent'),
              icon_url:
                'https://d142whjg6dsdg2.cloudfront.net/emoji/checkmark-green-circle.png'
            ),
            OpenStruct.new(
              to_id: 2,
              to_type: 'Goal',
              name: 'Vaycay',
              amount_in_cents: 15_00,
              transfer: OpenStruct.new(status: 'sent'),
              icon_url:
                'https://d142whjg6dsdg2.cloudfront.net/emoji/checkmark-green-circle.png'
            ),
            OpenStruct.new(
              to_id: 3,
              to_type: 'BillReserve',
              amount_in_cents: 25_00,
              name: 'Rent',
              transfer: OpenStruct.new(status: 'sent'),
              icon_url:
                'https://d142whjg6dsdg2.cloudfront.net/emoji/checkmark-green-circle.png'
            )
          ]
        )
      elsif params[:t] == 'change_req_reminder'
        ChangeRequestMailer.reminder(request: OpenStruct.new(user:))
      elsif params[:t] == 'change_req_approved'
        ChangeRequestMailer.approved(
          request:
            OpenStruct.new(
              user:,
              apply_to: %w[legal mailing],
              change_summary: {
                'legal' => {
                  previous: FactoryBot.build(:address).to_hash,
                  changed_to: FactoryBot.build(:address).to_hash
                },
                'mailing' => {
                  previous: FactoryBot.build(:address).to_hash,
                  changed_to: FactoryBot.build(:address).to_hash
                }
              }
            )
        )
      elsif params[:t] == 'change_req_submitted'
        ChangeRequestMailer.submitted(
          request:
            OpenStruct.new(
              user:,
              apply_to: %w[legal mailing],
              change_summary: {
                'legal' => {
                  previous: FactoryBot.build(:address).to_hash,
                  changed_to: FactoryBot.build(:address).to_hash
                },
                'mailing' => {
                  previous: FactoryBot.build(:address).to_hash,
                  changed_to: FactoryBot.build(:address).to_hash
                }
              }
            )
        )
      elsif params[:t] == 'vip_enabled'
        AccountMailer.vip_enabled(
          user:,
          account:
            OpenStruct.new(
              next_month_apy_string: '1.18%',
              team: OpenStruct.new(name: 'bobs')
            )
        )
      elsif params[:t] == 'rejected_joint'
        AccountApplicationMailer.rejected_joint(user)
      elsif params[:t] == 'rejected_individual'
        AccountApplicationMailer.rejected_individual(user:)
      elsif params[:t] == 'approved'
        account = Account.all.sample(1).first
        if params[:userType] == 'partner'
          AccountApplicationMailer.approved(
            user,
            account: Account.new,
            needs_funding: params[:funded] == 'false'
          )
        else
          AccountApplicationMailer.approved(
            user,
            account: Account.new,
            needs_funding: params[:funded] == 'false'
          )
        end
      elsif params[:t] == 'additional_approved'
        AccountApplicationMailer.additional_approved(
          user:,
          account:
            OpenStruct.new(
              team: OpenStruct.new(name: 'The Wiggles'),
              users: [
                OpenStruct.new(id: 1, name: 'Greg'),
                OpenStruct.new(id: 2, name: 'Murray')
              ]
            )
        )
      elsif params[:t] == 'individual_account_approved'
        AccountApplicationMailer.individual_account_approved(user:)
      elsif params[:t] == 'approved_with_referral'
        AccountApplicationMailer.approved(
          user,
          account:
            Account.new(
              referral_log:
                ReferralLog.new(
                  referred_payout_in_cents: 1000,
                  referral_link:
                    ReferralLink.new(
                      owner:
                        if params[:referrerType] == 'affiliate'
                          Affiliate.new(name: 'Affiliate')
                        else
                          User.new(first_name: 'Flora')
                        end
                    )
                )
            ),
          needs_funding: params[:funded] == 'false'
        )
      elsif params[:t] == '1099_form'
        AccountMailer.tax_1099(user:)
      elsif params[:t] == 'tax_address_confirmation'
        AccountMailer.tax_address_confirmation(
          user:
            OpenStruct.new(
              {
                referral_share_link:
                  'https://askzeta.com/a/user-referral-link-thats-fake'
              }.merge(
                { profile: OpenStruct.new(FactoryBot.build(:address).to_hash) }
              )
            )
        )
      elsif params[:t] == 'monthly_statement'
        user =
          OpenStruct.new(
            first_name: 'Noodle',
            active_teams:
              OpenStruct.new(
                with_open_accounts:
                  [Team.new(name: 'Power Couple')].tap do |teams|
                    teams.define_singleton_method(:joint) { self }
                    teams.define_singleton_method(:individual) { self }
                    teams.define_singleton_method(:exists?) { true }
                  end
              )
          )

        AccountMailer.monthly_statement(user:, date: Date.current)
      elsif params[:t] == 'account_close_warning'
        AccountMailer.account_close_warning(user:, account: Account.first)
      elsif params[:t] == 'close_account'
        AccountMailer.close_account(
          user:,
          account:
            OpenStruct.new(
              Account
                .new(
                  last_available_balance: params[:zero_bal] == 'false' ? 100 : 0
                )
                .attributes
                .merge(
                  :team => Team.new(name: 'Fakers'),
                  'joint?' => params[:team] == 'joint',
                  close_requester: params[:admin] == 'true' ? Admin.new : user
                )
            )
        )
      elsif params[:t] == 'close_inactive_account'
        AccountMailer.close_inactive_account(
          user:,
          account:
            OpenStruct.new(
              Account.new.attributes.merge(team: Team.new(name: 'BoBo'))
            )
        )
      elsif params[:t] == 'direct-deposit-form'
        AccountMailer.direct_deposit(
          user:,
          account: OpenStruct.new(team: OpenStruct.new(name: 'bobs'))
        )
      elsif params[:t] == 'account_locked'
        AccountMailer.locked(user:)
      elsif params[:t] == 'account_unlocked'
        AccountMailer.unlocked(user:)
      elsif params[:t] == 'overdrawn_reminder'
        AccountMailer.overdrawn_reminder(
          user:,
          account: Account.new(team: Team.new(name: 'Boopskis'))
        )
      elsif params[:t] == 'doc_request'
        reasons = if params[:reasons] == 'address_and_ssn'
                    ['ssn not verified',
                     'address not verified']
                  elsif params[:reasons] == 'address_or_fraud'
                    [
                      'address not verified'
                    ]
                  elsif params[:reasons] == 'ssn'
                    ['ssn not verified']
                  else
                    []
                  end
        DocumentationRequestMailer.application_manual_review(
          user: OpenStruct.new(email: 'test@askzeta.com', first_name: 'boop'),
          doc_req:
            OpenStruct.new(
              html_docs:
                DocumentationRequest.new(
                  requested_documents: [
                    Kyc::ManualReview::DocRequestCopyGenerator.new(kyc_datum: OpenStruct.new(
                      outcome_reasons: reasons,
                      user: OpenStruct.new(
                        profile: Profile.new(
                          street_address_1: '409 River Run Dr.', street_address_2: '', city: 'Palmyra', state: 'VA', zipcode: '22963'
                        )
                      )
                    )).email_copy
                  ]
                ).html_docs,
              source:
                OpenStruct.new(
                  account_applications: [OpenStruct.new(joint?: true)]
                )
            )
        )
      elsif params[:t] == 'doc_request_additional'
        DocumentationRequestMailer.application_manual_review(
          user: OpenStruct.new(email: 'test@askzeta.com', first_name: 'boop'),
          doc_req:
            OpenStruct.new(
              html_docs:
              DocumentationRequest.new(
                requested_documents: [
                  Kyc::ManualReview::DocRequestCopyGenerator.new(kyc_datum: OpenStruct.new(
                    outcome_reasons: ['ssn not verified',
                                      'address not verified'],
                    user: OpenStruct.new(
                      profile: Profile.new(
                        street_address_1: '409 River Run Dr.', street_address_2: '', city: 'Palmyra', state: 'VA', zipcode: '22963'
                      )
                    )
                  )).email_copy
                ]
              ).html_docs,
              source:
                OpenStruct.new(
                  account_applications: [
                    OpenStruct.new(
                      additional?: true,
                      result_account:
                        OpenStruct.new(
                          users: [
                            OpenStruct.new(name: 'Kevin Hopperkins'),
                            OpenStruct.new(name: 'BigKev Hopperkins')
                          ]
                        )
                    )
                  ]
                )
            )
        )
      elsif params[:t] == 'doc_request_companion'
        user = OpenStruct.new(email: 'test@askzeta.com',
                              first_name: 'Kenneth',
                              legal_name: 'Kenneth Shroud')
        companion = OpenStruct.new(host_user: user,
                                   first_name: 'David',
                                   legal_name: 'David Achter',
                                   email: 'companion@askzeta.com')
        DocumentationRequestMailer.companion_manual_review(
          user: params[:as_companion] == 'true' ? companion : user,
          companion:,
          doc_req:
              DocumentationRequest.new(
                requested_documents: [
                  Kyc::ManualReview::DocRequestCopyGenerator.new(kyc_datum: OpenStruct.new(
                    outcome_reasons: ['ssn not verified',
                                      'address not verified'],
                    user: User.new(
                      profile: Profile.new(
                        street_address_1: '409 River Run Dr.', street_address_2: '', city: 'Palmyra', state: 'VA', zipcode: '22963'
                      )
                    )
                  )).email_copy

                ],
                source: PersonApplication.new(
                  account_applications: [
                    AccountApplication.new(
                      application_type: 'additional',
                      result_account:
                        Account.new(
                          users: [
                            User.new(first_name: 'Kevin Hopperkins'),
                            User.new(first_name: 'BigKev Hopperkins')
                          ],
                          team: Team.new(name: 'The Hopperkins')
                        )
                    )
                  ]
                )
              )
        )
      elsif params[:t] == 'doc_request_manual'
        DocumentationRequestMailer.manually_sent_reminder(
          user:
            OpenStruct.new(
              email: 'test@askzeta.com',
              first_name: 'Jebbery',
              partner: OpenStruct.new(first_name: 'Booplet')
            ),
          doc_req:
          DocumentationRequest.new(
            requested_documents: [
              Kyc::ManualReview::DocRequestCopyGenerator.new(kyc_datum: OpenStruct.new(
                outcome_reasons: ['ssn not verified',
                                  'address not verified'],
                user: OpenStruct.new(
                  profile: Profile.new(
                    street_address_1: '409 River Run Dr.', street_address_2: '', city: 'Palmyra', state: 'VA', zipcode: '22963'
                  )
                )
              )).email_copy
            ]
          )
        )
      elsif params[:t] == 'manually_sent_partner_reminder'
        DocumentationRequestMailer.manually_sent_partner_reminder(
          user:
            OpenStruct.new(
              email: 'test@askzeta.com',
              first_name: 'Daddy Warbucks',
              partner: OpenStruct.new(first_name: 'Annie')
            )
        )
      elsif params[:t] == 'charge_off'
        AccountMailer.charge_off(user:, possible_close_date: Date.current)
      elsif params[:t] == 'interest_rate_change'
        AccountMailer.interest_rate_change(
          user:,
          new_rate: 1.234,
          effective_date: Date.current
        )
      elsif params[:t] == 'interest_rate_decrease'
        AccountMailer.interest_rate_decrease(
          user:,
          old_apy_string: '2.45',
          new_apy_string: '2.20',
          effective_date: 1.month.from_now.beginning_of_month
        )
      elsif params[:t] == 'june_2022_attestation'
        AccountMailer.june_2022_attestation(user:)
      elsif params[:t] == 'partner_manual_review'
        DocumentationRequestMailer.partner_manual_review(
          user:,
          partner: OpenStruct.new(first_name: 'Courtney'),
          account_application: AccountApplication.new(account_type: 'joint')
        )
      elsif params[:t] == 'converted'
        ReferralMailer.converted(
          recipient:
            OpenStruct.new(
              email: 'test@askzeta.com',
              first_name: 'Ciri',
              id: 1
            ),
          log:
            OpenStruct.new(
              referred_account:
                OpenStruct.new(
                  users: [
                    OpenStruct.new(first_name: 'Yennefer'),
                    OpenStruct.new(first_name: 'Geralt')
                  ]
                ),
              referral_link: OpenStruct.new(owner_id: 1),
              referral_offer: OpenStruct.new(code: ReferralOffer::DEFAULT)
            )
        )
      elsif params[:t] == 'deactivated_referral_link'
        ReferralMailer.deactivated_referral_link(
          recipient:
            OpenStruct.new(email: 'test@askzeta.com', first_name: 'Todd')
        )
      elsif params[:t] == 'referrer_converted_full'
        ReferralMailer.referrer_converted_full(
          recipient:
            OpenStruct.new(
              id: 1,
              email: 'test@askzeta.com',
              first_name: 'Todd',
              referral_share_link: 'https://askzeta.com'
            ),
          log:
            OpenStruct.new(
              referral_link: OpenStruct.new(owner_id: 1),
              referred_user_id: 1,
              referral_offer: OpenStruct.new(code: ReferralOffer::DEFAULT),
              referred_account:
                OpenStruct.new(
                  users: [
                    OpenStruct.new(first_name: 'Rodney'),
                    OpenStruct.new(first_name: 'Cleetus')
                  ]
                ),
              referrer_payout_in_cents: 1000
            )
        )
      elsif params[:t] == 'referred_converted_full'
        ReferralMailer.referred_converted_full(
          recipient:
            OpenStruct.new(
              id: 1,
              email: 'test@askzeta.com',
              first_name: 'Todd',
              partners: [OpenStruct.new(first_name: 'BobJones')]
            ),
          log:
            OpenStruct.new(
              referred_user_id: 1,
              referral_offer: OpenStruct.new(code: ReferralOffer::DEFAULT),
              referrer_name: 'Bob',
              referred_payout_in_cents: 1000
            )
        )
      elsif params[:t] == 'card_sent'
        address = FactoryBot.build(:address)
        user =
          OpenStruct.new(
            email: 'a@b.com',
            first_name: 'Noodle',
            cards_delivery_address_obj:
              OpenStruct.new(
                street_address_1: address.street_line_1,
                street_address_2: address.street_line_2,
                city: address.city,
                state: address.state,
                zipcode: address.postal_code
              )
          )
        CardMailer.sent(user:, account: Account.first)
      elsif params[:t] == 'card_sent_reminder'
        address = FactoryBot.build(:address)
        user =
          OpenStruct.new(
            email: 'a@b.com',
            first_name: 'Noodle',
            cards_delivery_address_obj:
              OpenStruct.new(
                street_address_1: address.street_line_1,
                street_address_2: address.street_line_2,
                city: address.city,
                state: address.state,
                zipcode: address.postal_code
              )
          )
        CardMailer.sent_reminder(user:)
      elsif params[:t] == 'card_added_to_wallet'
        CardMailer.added_to_wallet(
          user:
            OpenStruct.new(
              email: 'bork@pork.spork',
              first_name: 'Bork',
              timezone: 'America/Los_Angeles'
            ),
          digital_wallet_token:
            DigitalWalletToken.new(
              card:
                Card.new(
                  id: 123,
                  last_four: '0123',
                  account: Account.new(account_type: Account::JOINT_TYPE),
                  modality: 'virtual'
                ),
              token_requestor_name: 'android_pay',
              status: 'active',
              external_updated_at: 20.minutes.ago
            )
        )
      elsif params[:t] == 'reset_password'
        UserMailer.reset_password(
          user:
            User.new(
              email: 'test@test.com',
              reset_password_code: rand(100_000..999_999)
            )
        )
      elsif params[:t] == 'july_tos_update'
        UserMailer.july_tos_mailer(user: User.new(email: 'test@test.com'))
      elsif params[:t] == 'profile_changed'
        UserMailer.profile_changed(
          user:,
          fields: %w[password email address phone_number]
        )
      elsif params[:t] == 'two_factor_code'
        user.two_factor_code = '666999'
        UserMailer.two_factor_code(user:)
      elsif params[:t] == 'new_admin_digest'
        digest =
          OpenStruct.new(
            user:,
            comments: [
              Comment.new(body: 'hey there', created_at: 20.minutes.ago),
              Comment.new(body: 'you have new', created_at: 5.minutes.ago),
              Comment.new(
                body: 'messages from your partner',
                created_at: 20.seconds.ago
              )
            ]
          )
        MessageMailer.admin_message_digest(digest:, admin_view: true)
      elsif params[:t] == 'new_message_digest'
        digest =
          OpenStruct.new(
            user:,
            comments: [
              Comment.new(body: 'hey there', created_at: 20.minutes.ago),
              Comment.new(body: 'you have new', created_at: 5.minutes.ago),
              Comment.new(
                body: 'messages from your partner',
                created_at: 20.seconds.ago
              )
            ]
          )
        MessageMailer.message_digest(digest:)
      elsif params[:t] == 'direct_deposit'
        AccountMailer.direct_deposit(
          user:,
          account: OpenStruct.new(team: OpenStruct.new(name: 'bobs')),
          no_attachment: true
        )
      elsif params[:t] == 'check_deposit_returned'
        CheckDepositMailer.returned(
          check_deposit:
            CheckDeposit.new(
              creator: User.new(first_name: 'Admin'),
              submitted_at: 1.day.ago
            ),
          user: User.new(first_name: 'Admin', email: 'test@askzeta.com')
        )
      elsif params[:t] == 'check_deposit_submitted'
        CheckDepositMailer.submitted(
          check_deposit:
            CheckDeposit.new(
              creator: User.new(first_name: 'Admin', id: 1),
              creator_id: 1,
              submitted_at: 1.day.ago,
              amount_in_cents: 123_45,
              to: Account.new(team: Team.new(name: 'Bingo'))
            ),
          user: User.new(first_name: 'Admin', email: 'test@askzeta.com', id: 1)
        )
      elsif params[:t] == 'check_deposit_submitted_partner'
        CheckDepositMailer.submitted(
          check_deposit:
            CheckDeposit.new(
              creator: User.new(first_name: 'Marcus-Aurelius', id: 2),
              submitted_at: 1.day.ago,
              amount_in_cents: 123_45,
              to: BillReserve.new(bill: Bill.new(name: 'Booplesnoot'))
            ),
          user: User.new(first_name: 'Admin', email: 'test@askzeta.com', id: 3)
        )
      elsif params[:t] == 'check_deposit_error'
        CheckDepositMailer.error(
          check_deposit:
            CheckDeposit.new(
              creator: User.new(first_name: 'Admin'),
              submitted_at: 1.day.ago
            ),
          user: User.new(first_name: 'Admin', email: 'test@askzeta.com')
        )
      elsif params[:t] == 'transaction_refunded'
        TransactionMailer.refund(
          user:,
          transaction:
            OpenStruct.new(
              amount_in_cents: 123_45,
              card:
                OpenStruct.new(
                  user: OpenStruct.new(first_name: 'Bob'),
                  modality: 'virtual'
                ),
              occurred_at: Time.current,
              name: Faker::Company.name
            )
        )
      elsif params[:t] == 'transfer_digest'
        account = Account.new(team: Team.new(name: 'Blob'))
        TransferMailer.digest(
          digest:
            OpenStruct.new(
              user:,
              transfers: [
                Transfer.new(
                  id: 1,
                  account:,
                  amount_in_cents: 12_345,
                  to:
                    Counterparty.new(
                      name: 'Bob the Builder',
                      plaid_institution_name: 'Bank of America',
                      mask: '1234'
                    ),
                  from: account,
                  memo: 'For the thing',
                  processed_at: 1.day.from_now,
                  provider: 'ach'
                ),
                Transfer.new(
                  id: 1,
                  account:,
                  amount_in_cents: 12_345,
                  to:
                    Counterparty.new(
                      name: 'Bob the Builder',
                      plaid_institution_name: 'Caffiene Bank',
                      mask: '4321'
                    ),
                  from: account,
                  memo: 'For the thing',
                  processed_at: 1.day.from_now,
                  provider: 'ach'
                ),
                Transfer.new(
                  id: 1,
                  account:,
                  amount_in_cents: 321,
                  from:
                    Counterparty.new(
                      name: 'Bob the Builder',
                      plaid_institution_name: 'Bank of America',
                      mask: '1234'
                    ),
                  to: account,
                  memo: 'For the thing',
                  processed_at: 1.day.from_now,
                  provider: 'ach'
                )
              ]
            )
        )
      elsif params[:t] == 'transfer_error'
        user = User.new(first_name: 'Person', email: 'test@test.com')
        TransferMailer.error(
          user:,
          transfer:
            OpenStruct.new(
              :id => 1,
              :from => Counterparty.new(name: 'Bob the Builder',
                                        plaid_institution_name: 'Bob Bank',
                                        mask: '1234'),
              :to => Goal.new(nickname: 'Bobanne the Builder'),
              :account => OpenStruct.new(team: Team.new(name: 'Bingo')),
              :creator => User.new(first_name: 'Alice'),
              :process_on => Date.current,
              :processed_at => Time.current,
              :frequency => 'onetime',
              :amount_in_cents => 12_345,
              :cancelation_code => params[:code],
              'astra?' => params[:code] == 'astra_failed'
            ),
          admin_preview: true
        )
      elsif params[:t] == 'transfer_cashed'
        TransferMailer.cashed(
          user:,
          transfer:
            OpenStruct.new(
              id: 1,
              to: Counterparty.new(name: 'Bob the Builder'),
              creator: User.new(first_name: 'Alice'),
              provider: Transfer::CHECK_ISSUE_KEY,
              check?: true,
              cleared_at: Time.current,
              process_on: Date.current,
              frequency: 'onetime',
              amount_in_cents: 12_345
            ),
          admin_preview: true
        )
      elsif params[:t] == 'transfer_returned'
        user = User.new(first_name: 'Person', email: 'test@test.com')
        TransferMailer.returned(
          user:,
          transfer:
            OpenStruct.new(
              id: 1,
              to: Counterparty.new(name: 'Bob the Builder'),
              creator: User.new(first_name: 'Alice'),
              provider: Transfer::CHECK_ISSUE_KEY,
              process_on: Date.current,
              frequency: 'onetime',
              amount_in_cents: 12_345
            ),
          admin_preview: true
        )
      elsif params[:t] == 'transfer_refunded'
        user = User.new(first_name: 'Person', email: 'test@test.com')
        TransferMailer.refunded(
          user:,
          transfer:
            OpenStruct.new(
              id: 1,
              to: Counterparty.new(name: 'Bob the Builder'),
              creator: User.new(first_name: 'Alice'),
              check?: true,
              process_on: Date.current,
              frequency: 'onetime',
              amount_in_cents: 12_345,
              status:
                params.has_key?(:dishonored) ? 'dishonored' : 'stop_payment'
            ),
          admin_preview: true
        )
      elsif params[:t] == 'ach_recipient'
        TransferMailer.counterparty_notification(
          transfer:
            OpenStruct.new(
              to: Counterparty.new(name: 'Bob the Builder'),
              account:
                Account.new(
                  owners: [
                    User.new(first_name: 'Alice'),
                    User.new(first_name: 'Daniel')
                  ]
                ),
              creator: User.new(first_name: 'Alice'),
              amount_in_cents: 12_345,
              notes: 'For the thing'
            ),
          admin_preview: true
        )
      elsif params[:t] == 'check_issue_recipient'
        TransferMailer.counterparty_notification(
          transfer:
            OpenStruct.new(
              to: Counterparty.new(name: 'Bob the Builder'),
              account:
                Account.new(
                  owners: [
                    User.new(first_name: 'Alice'),
                    User.new(first_name: 'Daniel')
                  ]
                ),
              creator:
                OpenStruct.new(
                  name: 'Alice Jennings',
                  first_name: 'Alice',
                  email: '',
                  partner: OpenStruct.new(name: 'Daniel Wyatt')
                ),
              amount_in_cents: 12_345,
              memo: 'For the thing'
            ),
          admin_preview: true
        )
      elsif params[:t] == 'payment_reminder'
        TransferMailer.reminder(
          user:,
          transfers: [
            Transfer.new(
              id: 1,
              amount_in_cents: 12_345,
              to: Counterparty.new(name: 'Bob the Builder'),
              from: Account.new(account_type: Account::JOINT_TYPE),
              memo: 'For the thing',
              process_on: 1.day.from_now,
              provider: 'ach'
            ),
            Transfer.new(
              id: 1,
              amount_in_cents: 12_345,
              to: Counterparty.new(name: 'Chaos Incarnate'),
              from: Account.new(account_type: Account::JOINT_TYPE),
              memo: 'You know what you did',
              process_on: 1.day.from_now,
              provider: 'check'
            )
          ]
        )
      elsif params[:t] == 'payment_digest'
        PaysomeoneMailer.digest(
          digest:
            OpenStruct.new(
              user:,
              payments: [
                OpenStruct.new(
                  amount_in_cents: 55_000,
                  to_name: 'Mom',
                  from_name: 'Available to Spend',
                  type: 'Wire',
                  memo: 'Thanks ma',
                  send_date: Date.current,
                  estimated_arrival_dates:
                    OpenStruct.new(from: Date.current, to: Date.current + 1.day)
                ),
                OpenStruct.new(
                  amount_in_cents: 123_00,
                  to_name: 'My Dog',
                  from_name: 'Fancy Goal',
                  type: 'ACH',
                  memo: 'For tolerating me',
                  send_date: Date.current,
                  estimated_arrival_dates:
                    OpenStruct.new(
                      from: Date.current + 2.days,
                      to: Date.current + 3.days
                    )
                )
              ]
            )
        )
      elsif params[:t].in?(%w[wire_created wire_processed])
        WireMailer.send(
          params[:t],
          user: User.kevin,
          transfer:
            OpenStruct.new(
              id: 1,
              account: OpenStruct.new(mask: 1234),
              notes: 'Buy me a pony',
              amount_in_cents: 123_00,
              to: OpenStruct.new(nickname: 'Mom'),
              from: OpenStruct.new(nickname: 'Available to Spend'),
              processed_at: Date.current
            )
        )
      elsif params[:t] == 'scheduled_maintenance'
        now_est = Time.current.in_time_zone('America/New_York')

        MaintenanceMailer.scheduled_maintenance(
          user: OpenStruct.new(first_name: 'Sam'),
          date: Date.current,
          start_time: '8pm',
          end_time: '10pm EDT'
        )
      elsif params[:t] == 'additional_owner_revoked'
        user = OpenStruct.new(email: 'bogus@askzeta.com')
        invitation =
          OpenStruct.new(
            first_name: 'Lilmater',
            last_name: 'Tomater',
            account:
              OpenStruct.new(
                team: OpenStruct.new(name: 'Garden Kingdom'),
                users: [
                  User.new(first_name: 'Kevin', last_name: 'Hopperkins'),
                  User.new(first_name: 'Master', last_name: 'Tomater')
                ]
              )
          )
        InvitationMailer.additional_owner_revoked(user, invitation)
      elsif params[:t] == 'additional_account_closed_notifier'
        invitation =
          OpenStruct.new(
            first_name: 'Lilmater',
            last_name: 'Tomater',
            account:
              OpenStruct.new(
                involved_in_fraud?: params[:fraud] == 'true',
                team: OpenStruct.new(name: 'Garden Kingdom'),
                users: [
                  User.new(first_name: 'Kevin', last_name: 'Hopperkins'),
                  User.new(first_name: 'Master', last_name: 'Tomater')
                ]
              )
          )
        InvitationMailer.additional_account_closed_notifier(invitation)
      elsif params[:t] == 'additional_owner_notifier'
        user = OpenStruct.new(email: 'bogus@askzeta.com')
        invitation =
          OpenStruct.new(
            first_name: 'Lilmater',
            last_name: 'Tomater',
            sender: User.new(first_name: 'Kevin', last_name: 'Hopperkins'),
            claim_url: 'https://askzeta.com/thisDoesntExist',
            account:
              OpenStruct.new(
                users: [
                  User.new(first_name: 'Kevin', last_name: 'Hopperkins'),
                  User.new(first_name: 'Master', last_name: 'Tomater')
                ],
                team: OpenStruct.new(name: 'Garden Kingdom')
              ),
            expires_at: 10.days.from_now
          )
        InvitationMailer.additional_owner_notifier(user, invitation)
      elsif params[:t] == 'additional_owner_invite'
        account =
          OpenStruct.new(
            users: [
              User.new(first_name: 'Kevin', last_name: 'Hopperkins'),
              User.new(first_name: 'Master', last_name: 'Tomater')
            ],
            team: OpenStruct.new(name: 'Garden Kingdom')
          )
        base = {
          first_name: 'Lilmater',
          last_name: 'Tomater',
          sender: User.new(first_name: 'Kevin', last_name: 'Hopperkins'),
          claim_url: 'https://askzeta.com/thisDoesntExist',
          account:,
          expires_at: 10.days.from_now
        }
        invitation =
          if params[:user_type] == 'new'
            OpenStruct.new(base)
          elsif params[:user_type] == 'existing_no_accounts'
            OpenStruct.new(
              base.merge(
                existing_user:
                  OpenStruct.new(accounts: OpenStruct.new(open: []))
              )
            )
          else
            OpenStruct.new(
              base.merge(
                existing_user:
                  OpenStruct.new(
                    accounts:
                      OpenStruct.new(
                        open: [Account.new(team: Team.new(name: 'Woozles'))]
                      )
                  )
              )
            )
          end

        InvitationMailer.additional_owner_invited(invitation)
      elsif params[:t] == 'additional_owner_invite_reminder'
        account =
          OpenStruct.new(
            users: [
              User.new(first_name: 'Kevin', last_name: 'Hopperkins'),
              User.new(first_name: 'Master', last_name: 'Tomater')
            ],
            team: OpenStruct.new(name: 'Garden Kingdom')
          )
        base = {
          first_name: 'Lilmater',
          last_name: 'Tomater',
          sender: User.new(first_name: 'Kevin', last_name: 'Hopperkins'),
          claim_url: 'https://askzeta.com/thisDoesntExist',
          account:,
          expires_at: 10.days.from_now
        }
        invitation =
          if params[:user_type] == 'new'
            OpenStruct.new(base)
          elsif params[:user_type] == 'existing_no_accounts'
            OpenStruct.new(
              base.merge(
                existing_user:
                  OpenStruct.new(accounts: OpenStruct.new(open: []))
              )
            )
          else
            OpenStruct.new(
              base.merge(
                existing_user:
                  OpenStruct.new(
                    accounts:
                      OpenStruct.new(
                        open: [Account.new(team: Team.new(name: 'Woozles'))]
                      )
                  )
              )
            )
          end

        InvitationMailer.additional_owner_invited_reminder(invitation)
      elsif params[:t] == 'additional_owner_rejected'
        user = OpenStruct.new(email: '', first_name: 'Fraudy')
        account =
          OpenStruct.new(
            users: [
              User.new(first_name: 'Kevin', last_name: 'Hopperkins'),
              User.new(first_name: 'Master', last_name: 'Tomater')
            ],
            team: OpenStruct.new(name: 'Garden Kingdom')
          )
        AccountApplicationMailer.rejected_additional_owner(
          user:,
          account:
        )
      elsif params[:t] == 'rejected_companion'
        AccountApplicationMailer.rejected_companion(
          user: OpenStruct.new,
          account: OpenStruct.new,
          companion: OpenStruct.new(legal_name: 'Billy Dale')
        )
      elsif params[:t] == 'incoming_ach_data_failed'
        account =
          OpenStruct.new(
            users: [
              User.new(first_name: 'Kevin', last_name: 'Hopperkins'),
              User.new(first_name: 'Master', last_name: 'Tomater')
            ],
            team: OpenStruct.new(name: 'Garden Kingdom')
          )
        IncomingAchDataMailer.failed(
          user:,
          iad: OpenStruct.new(
            company_name: 'WartCo',
            external_created_at: 1.day.ago,
            account:
          )
        )
      elsif params[:t] == 'sunset_with_funds'
        UserMailer.sunset_with_funds(user:)
      elsif params[:t] == 'sunset_without_funds'
        UserMailer.sunset_without_funds(user:)
      elsif params[:t] == 'sunset_reminder'
        UserMailer.sunset_reminder(user:)
      elsif params[:t] == 'account_was_sunset'
        UserMailer.account_was_sunset(user:)
      else
        OpenStruct.new(body: '')
      end

    render html: obj.body.to_s.html_safe
  end
end
