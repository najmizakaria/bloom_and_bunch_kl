const stripeSandboxMode = 'stripe_sandbox';
const stripeLiveMode = 'stripe_live';

bool isStripePaymentMode(Object? mode) =>
    mode == stripeSandboxMode || mode == stripeLiveMode;

bool isSandboxPaymentMode(Object? mode) =>
    mode == stripeSandboxMode || mode == 'toyyibpay_sandbox';

bool isOnlinePaymentMode(Object? mode) =>
    mode == stripeLiveMode || isSandboxPaymentMode(mode);

String paymentMethodLabel(Object? mode) => switch (mode) {
  stripeLiveMode => 'Stripe',
  stripeSandboxMode => 'Stripe checkout',
  'toyyibpay_sandbox' => 'ToyyibPay',
  'manual' => 'Manual payment',
  'demo' => 'No payment required',
  'sandbox' => 'Online checkout activity',
  null || '' => 'Payment method unavailable',
  _ => mode.toString(),
};

String paymentStatusLabel(String status, {Object? orderMode}) =>
    switch (status) {
      'paid' when isSandboxPaymentMode(orderMode) => 'Checkout complete',
      'paid' => 'Paid',
      'pending' => 'Pending',
      'expired' => 'Expired',
      'not_required' => 'Not required',
      'needs_review' => 'Needs review',
      'refunded' => 'Refunded',
      '' => 'Unknown',
      _ => status,
    };
