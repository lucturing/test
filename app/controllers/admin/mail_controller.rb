class Admin::MailController < AdminController
  before_action :require_admin, except: %i[index preview]
  layout 'mailer', except: :index

  def index; end

  def preview
    user = PfmUser.find_by(email: 'demo@askzeta.com')&.user || User.first
    obj =
      if params[:t] == 'invited'
        InvitationMailer.invited(
          Invitation.new(sender: user, email: 'test@test.com')
        )
      elsif params[:t] == 'invite_reminder'
        InvitationMailer.reminder(
          Invitation.new(sender: user),
          email: 'test@test.com'
        )
      elsif params[:t] == 'birthday'
        UserMailer.birthday(user: user)
      elsif params[:t] == 'anniversary'
        user =
          OpenStruct.new(
            first_name: 'Test',
            email: 'test@askzeta.com',
            partner: OpenStruct.new(first_name: 'Bob')
          )
        UserMailer.anniversary(user: user)
      elsif params[:t] == 'submit_reminder'
        AccountApplicationMailer.reminder(user)
      elsif params[:t] == 'first_reminder'
        AccountApplicationMailer.first_reminder(user)
      elsif params[:t] == 'rejected'
        AccountApplicationMailer.rejected(user)
      elsif params[:t] == 'equifax_rejected'
        AccountApplicationMailer.equifax_rejected(user)
      elsif params[:t] == 'invalid_id_rejected'
        AccountApplicationMailer.invalid_id_rejected(user)
      elsif params[:t] == 'approved'
        if params[:userType] == 'partner'
          AccountApplicationMailer.approved(
            OpenStruct.new(
              first_name: 'Test',
              last_name: 'User',
              team_name: 'Bojangles',
              user_type: 'partner',
              partner: OpenStruct.new(first_name: 'Primary'),
              accounts: [OpenStruct.new]
            )
          )
        else
          AccountApplicationMailer.approved(
            OpenStruct.new(
              first_name: 'Test',
              last_name: 'User',
              team_name: 'Bojangles',
              user_type: 'primary',
              partner: OpenStruct.new(first_name: 'Partner'),
              accounts: Account.where(id: Account.last.id)
            )
          )
        end
      elsif params[:t] == 'welcome_part_two'
        UserMailer.welcome_part_two(user: user)
      elsif params[:t] == 'fund_account'
        AccountMailer.fund_account(user: user)
      elsif params[:t] == 'fund_account_reminder'
        AccountMailer.fund_account_reminder(user: user)
      elsif params[:t] == 'monthly_statement'
        AccountMailer.monthly_statement(
          user: user,
          statement:
            Statement.new(date: Date.current, url: 'https://www.askzeta.com')
        )
      elsif params[:t] == 'account_close_warning'
        AccountMailer.account_close_warning(user: user, account: Account.first)
      elsif params[:t] == 'close_account'
        AccountMailer.close_account(user: user, account: Account.first)
      elsif params[:t] == 'direct-deposit-form'
        AccountMailer.direct_deposit(
          user: user,
          account:
            if params[:account_id]
              Account.find_by(id: params[:account_id])
            else
              Account.first
            end
        )
      elsif params[:t] == 'account_locked'
        AccountMailer.locked(user: user)
      elsif params[:t] == 'account_unlocked'
        AccountMailer.unlocked(user: user)
      elsif params[:t] == 'overdrawn_reminder'
        AccountMailer.overdrawn_reminder(user: user)
      elsif params[:t] == 'doc_request'
        DocumentationRequestMailer.application_manual_review(
          user:
            OpenStruct.new(
              delivery_email: 'test@askzeta.com',
              first_name: 'boop'
            ),
          doc_req:
            DocumentationRequest.new(
              file_request_link: 'https://placekitten.com/',
              requested_documents: [
                Kyc::ManualReview::OutcomeMapper::ADDRESS_AND_SSN_COPY
              ]
            )
        )
      elsif params[:t] == 'partner_manual_review'
        DocumentationRequestMailer.partner_manual_review(user: User.first)
      elsif params[:t] == 'converted'
        ReferralMailer.converted(
          recipient:
            OpenStruct.new(
              delivery_email: 'test@askzeta.com',
              first_name: 'Ciri'
            ),
          log:
            OpenStruct.new(
              referred_account:
                OpenStruct.new(
                  users: [
                    OpenStruct.new(first_name: 'Yennefer'),
                    OpenStruct.new(first_name: 'Geralt')
                  ]
                )
            )
        )
      elsif params[:t] == 'deactivated_referral_link'
        ReferralMailer.deactivated_referral_link(
          recipient:
            OpenStruct.new(
              delivery_email: 'test@askzeta.com',
              first_name: 'Todd'
            )
        )
      elsif params[:t] == 'use_card_reminder'
        CardMailer.use_card_reminder(user: user)
      elsif params[:t] == 'card_sent'
        CardMailer.sent(user: user)
      elsif params[:t] == 'sent_reminder'
        CardMailer.sent_reminder(user: user)
      elsif params[:t] == 'reset_password'
        UserMailer.reset_password(
          pfm_user:
            PfmUser.new(
              email: 'test@test.com',
              reset_password_token: rand(100_000..999_999)
            )
        )
      elsif params[:t] == 'profile_changed'
        UserMailer.profile_changed(
          user: user,
          fields: %w[password email address phone_number]
        )
      elsif params[:t] == 'two_factor_code'
        UserMailer.two_factor_code(user: user)
      elsif params[:t] == 'new_admin_digest'
        digest =
          OpenStruct.new(
            user: user,
            comments: [
              Comment.new(body: 'hey there', created_at: 20.minutes.ago),
              Comment.new(body: 'you have new', created_at: 5.minutes.ago),
              Comment.new(
                body: 'messages from your partner',
                created_at: 20.seconds.ago
              )
            ]
          )
        MessageMailer.admin_message_digest(digest: digest, admin_view: true)
      elsif params[:t] == 'new_message_digest'
        digest =
          OpenStruct.new(
            user: user,
            comments: [
              Comment.new(body: 'hey there', created_at: 20.minutes.ago),
              Comment.new(body: 'you have new', created_at: 5.minutes.ago),
              Comment.new(
                body: 'messages from your partner',
                created_at: 20.seconds.ago
              )
            ]
          )
        MessageMailer.message_digest(digest: digest)
      elsif params[:t] == 'direct_deposit'
        AccountMailer.direct_deposit(
          user: user,
          account: nil,
          no_attachment: true
        )
      elsif params[:t] == 'check_deposit_returned'
        CheckDepositMailer.returned(
          check_deposit:
            CheckDeposit.new(
              creator: User.new(pfm_user: PfmUser.new(first_name: 'Admin')),
              submitted_at: 1.day.ago
            ),
          user:
            User.new(
              pfm_user:
                PfmUser.new(first_name: 'Admin', email: 'test@askzeta.com')
            )
        )
      elsif params[:t] == 'check_deposit_submitted'
        CheckDepositMailer.submitted(
          check_deposit:
            CheckDeposit.new(
              creator: User.new(pfm_user: PfmUser.new(first_name: 'Admin')),
              submitted_at: 1.day.ago,
              amount_in_cents: 12_345
            ),
          user:
            User.new(
              pfm_user:
                PfmUser.new(first_name: 'Admin', email: 'test@askzeta.com')
            )
        )
      elsif params[:t] == 'check_deposit_error'
        CheckDepositMailer.error(
          check_deposit:
            CheckDeposit.new(
              creator: User.new(pfm_user: PfmUser.new(first_name: 'Admin')),
              submitted_at: 1.day.ago
            ),
          user:
            User.new(
              pfm_user:
                PfmUser.new(first_name: 'Admin', email: 'test@askzeta.com')
            )
        )
      elsif params[:t] == 'transfer_digest'
        user =
          User.new(
            pfm_user: PfmUser.new(first_name: 'Person', email: 'test@test.com')
          )
        account = Account.new
        TransferMailer.digest(
          digest:
            OpenStruct.new(user: user, transfers: Transfer.processed.sample(4))
        )
      elsif params[:t] == 'transfer_error'
        user =
          User.new(
            pfm_user: PfmUser.new(first_name: 'Person', email: 'test@test.com')
          )
        TransferMailer.error(
          user: user,
          transfer:
            OpenStruct.new(
              id: 1,
              to: Counterparty.new(name: 'Bob the Builder'),
              creator: User.new(pfm_user: PfmUser.new(first_name: 'Alice')),
              process_on: Date.current,
              frequency: 'onetime',
              amount_in_cents: 12_345
            ),
          admin_preview: true
        )
      elsif params[:t] == 'transfer_cashed'
        user =
          User.new(
            pfm_user: PfmUser.new(first_name: 'Person', email: 'test@test.com')
          )
        TransferMailer.cashed(
          user: user,
          transfer:
            OpenStruct.new(
              id: 1,
              to: Counterparty.new(name: 'Bob the Builder'),
              creator: User.new(pfm_user: PfmUser.new(first_name: 'Alice')),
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
        user =
          User.new(
            pfm_user: PfmUser.new(first_name: 'Person', email: 'test@test.com')
          )
        TransferMailer.returned(
          user: user,
          transfer:
            OpenStruct.new(
              id: 1,
              to: Counterparty.new(name: 'Bob the Builder'),
              creator: User.new(pfm_user: PfmUser.new(first_name: 'Alice')),
              provider: Transfer::CHECK_ISSUE_KEY,
              process_on: Date.current,
              frequency: 'onetime',
              amount_in_cents: 12_345
            ),
          admin_preview: true
        )
      elsif params[:t] == 'transfer_refunded'
        user =
          User.new(
            pfm_user: PfmUser.new(first_name: 'Person', email: 'test@test.com')
          )
        TransferMailer.refunded(
          user: user,
          transfer:
            OpenStruct.new(
              id: 1,
              to: Counterparty.new(name: 'Bob the Builder'),
              creator: User.new(pfm_user: PfmUser.new(first_name: 'Alice')),
              check?: true,
              process_on: Date.current,
              frequency: 'onetime',
              amount_in_cents: 12_345
            ),
          admin_preview: true
        )
      elsif params[:t] == 'bill_payment_recipient'
        BillPaymentMailer.counterparty_notification(
          bill_payment:
            BillPayment.where.not(deliver_by_date: nil).sample(1).first,
          admin_preview: true
        )
      elsif params[:t] == 'ach_recipient'
        TransferMailer.counterparty_notification(
          transfer:
            Transfer
              .where(context: PaySomeone::Query::CONTEXT)
              .sample(1)
              .first ||
              OpenStruct.new(
                to: Counterparty.new(name: 'Bob the Builder'),
                creator: User.new(pfm_user: PfmUser.new(first_name: 'Alice')),
                amount_in_cents: 12_345
              ),
          admin_preview: true
        )
      elsif params[:t] == 'check_issue_recipient'
        TransferMailer.counterparty_notification(
          transfer:
            OpenStruct.new(
              to: Counterparty.new(name: 'Bob the Builder'),
              creator:
                OpenStruct.new(
                  name: 'Alice Jennings',
                  pfm_user: OpenStruct.new(email: ''),
                  partner: OpenStruct.new(name: 'Daniel Wyatt')
                ),
              amount_in_cents: 12_345
            ),
          admin_preview: true
        )
      elsif params[:t] == 'fbo_whats_next'
        FboOptInMailer.whats_next(user: User.new)
      elsif params[:t] == 'fbo_reminder'
        FboOptInMailer.reminder(
          user: OpenStruct.new(email: 'admin@askzeta.com', first_name: 'Fabio')
        )
      elsif params[:t] == 'fbo_reminder2'
        FboOptInMailer.reminder2(
          user: OpenStruct.new(email: 'admin@askzeta.com', first_name: 'Fabio')
        )
      elsif params[:t] == 'fbo_announcement'
        FboOptInMailer.announcement(
          user: OpenStruct.new(email: 'admin@askzeta.com', first_name: 'Fabio')
        )
      elsif params[:t] == 'fbo_account_open'
        FboOptInMailer.account_open(
          user: OpenStruct.new(email: 'admin@askzeta.com', first_name: 'Fabio')
        )
      elsif params[:t] == 'fbo_direct_deposit_reminder'
        FboOptInMailer.direct_deposit_reminder(
          user: OpenStruct.new(email: 'admin@askzeta.com', first_name: 'Fabio')
        )
      elsif params[:t] == 'fbo_upgrade_checklist'
        FboOptInMailer.upgrade_checklist(
          user: OpenStruct.new(email: 'admin@askzeta.com', first_name: 'Fabio'),
          account: Account.first,
          team_name: 'Kardashianz'
        )
      elsif params[:t] == 'fbo_card_activation_reminder'
        FboOptInMailer.card_activation_reminder(
          user: OpenStruct.new(email: 'admin@askzeta.com', first_name: 'Fabio')
        )
      elsif params[:t] == 'fbo_last_chance_notice'
        FboOptInMailer.last_chance_notice(
          user: OpenStruct.new(email: 'admin@askzeta.com', first_name: 'Fabio')
        )
      elsif params[:t] == 'account_closure_non_opted_in'
        FboOptInMailer.account_closure_non_opted_in(
          user: OpenStruct.new(email: 'admin@askzeta.com', first_name: 'Slowbo')
        )
      elsif params[:t] == 'account_closure_opted_in_not_migrated'
        FboOptInMailer.account_closure_opted_in_not_migrated(
          user: OpenStruct.new(email: 'admin@askzeta.com', first_name: 'Slowbo')
        )
      elsif params[:t] == 'account_closure_migration_complete'
        FboOptInMailer.account_closure_migration_complete(
          user: OpenStruct.new(email: 'admin@askzeta.com', first_name: 'Slowbo')
        )
      elsif params[:t] == 'payment_digest'
        PaysomeoneMailer.digest(
          digest:
            OpenStruct.new(
              user:
                OpenStruct.new(email: 'admin@askzeta.com', first_name: 'Fabio'),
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
          user:
            OpenStruct.new(
              email: 'admin@askzeta.com',
              first_name: 'Party Parrot'
            ),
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
      elsif params[:t] == 'fbo_account_closed'
        FboOptInMailer.account_closed(
          close_type: params[:close_type] || 'migrated',
          closed_account: OpenStruct.new(mask: '0x0x'),
          fbo_account: OpenStruct.new(mask: 'x1x1'),
          user:
            OpenStruct.new(
              email: 'test@test.com',
              first_name: 'Testy',
              partner: OpenStruct.new(first_name: 'Dave')
            )
        )
      elsif params[:t] == 'january_downtime'
        AccountMailer.january_downtime(user: user)
      else
        OpenStruct.new(body: '')
      end
    if params[:t].in?(%w[remind_to_activate use_card_reminder])
      render html:
               "<body>#{obj.body.to_s.gsub("\n", '<br />')}</body>".html_safe
    else
      render html: obj.body.to_s.html_safe
    end
  end
end
