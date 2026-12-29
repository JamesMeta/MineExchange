import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// A titled paragraph in a help topic.
class PolicyHelpSection {
  final String heading;
  final String body;

  const PolicyHelpSection(this.heading, this.body);
}

/// A piece of advice: a trend the owner may be seeing, and what to try.
class PolicyHelpTip {
  final String trend;
  final String advice;

  const PolicyHelpTip(this.trend, this.advice);
}

/// The help shown for the Policy tab's tools: how each works, and advice
/// for trends an owner may run into.
enum PolicyHelpTopic {
  tax(
    title: 'How sales tax works',
    icon: Icons.percent,
    colorTheme: AppColorThemes.diamond,
    sections: [
      PolicyHelpSection(
        'What it does',
        'Your tax rate is added to the price buyers pay for anything your '
            'citizens sell. With a 10% tax, a \$100 item costs the buyer \$110. '
            'The extra \$10 goes to your colony as tax income.',
      ),
      PolicyHelpSection(
        'Tax and the international market',
        'Buyers compare prices across every colony. Your tax makes your '
            'citizens\' goods cost more than the same goods from a colony with '
            'a lower tax, and any tariffs other colonies place on you are added '
            'on top. A low tax keeps your citizens competitive abroad. A high '
            'tax earns more on each sale but can send buyers, especially AI '
            'buyers, to cheaper colonies.',
      ),
      PolicyHelpSection(
        'Finding the balance',
        'Tax income is sales times your rate, so a higher rate only earns more '
            'if sales don\'t fall faster than the rate rises. Change the rate in '
            'small steps and watch your GDP for a few days before changing it '
            'again.',
      ),
    ],
    tips: [
      PolicyHelpTip(
        'GDP fell after you raised taxes',
        'Your citizens are being priced out. Lower the rate back towards where '
            'it was.',
      ),
      PolicyHelpTip(
        'Tax income dropped after a tax increase',
        'Sales fell by more than the rate went up. Return to the old rate; it '
            'was earning you more.',
      ),
      PolicyHelpTip(
        'Your citizens\' listings sit unsold',
        'Other colonies are probably cheaper. A lower tax brings your '
            'citizens\' prices down without them cutting their own.',
      ),
      PolicyHelpTip(
        'Several colonies have tariffs on you',
        'Your goods already cost more in their markets. A lower tax helps make '
            'up for it.',
      ),
      PolicyHelpTip(
        'Sales are strong and GDP keeps growing',
        'You likely have room to raise the tax. Go up 1–2% at a time and check '
            'that sales hold.',
      ),
      PolicyHelpTip(
        'You need money quickly for a campaign or bailout',
        'A short tax rise works, but expect slower trade. Lower it again once '
            'you have what you need.',
      ),
    ],
  ),
  tariffs(
    title: 'How tariffs work',
    icon: Icons.block_outlined,
    colorTheme: AppColorThemes.warning,
    sections: [
      PolicyHelpSection(
        'What a tariff does',
        'A tariff on another colony raises the price your citizens pay for '
            'that colony\'s goods. With a 20% tariff, a \$100 item from them '
            'costs your citizens \$120. Your citizens can still buy from them; '
            'it just costs more.',
      ),
      PolicyHelpSection(
        'Defending your own industries',
        'If a foreign colony sells the same goods as your citizens but '
            'cheaper, your citizens can\'t compete, even with buyers in your own '
            'colony. A tariff makes the foreign goods dearer at home, so your '
            'citizens\' products get a fair chance in your market and your '
            'industries can grow instead of being outcompeted.',
      ),
      PolicyHelpSection(
        'What tariffs cost you',
        'Tariffs raise prices for your own citizens too: anything they still '
            'buy from that colony costs more. The other colony may also '
            'retaliate with a tariff of its own, making your citizens\' goods '
            'dearer in their market. A trade war hurts both sides.',
      ),
    ],
    tips: [
      PolicyHelpTip(
        'A foreign colony undercuts your citizens on the goods they make',
        'A moderate tariff of 10–30% on that colony protects your citizens '
            'without cutting off trade.',
      ),
      PolicyHelpTip(
        'Your citizens rely on a colony for goods they can\'t make',
        'Avoid tariffing it. You would only raise your own citizens\' costs.',
      ),
      PolicyHelpTip(
        'A colony placed a tariff on you',
        'Retaliating puts pressure on them, but raises prices at home too. '
            'Match their rate rather than going higher, and lift it if they '
            'lift theirs.',
      ),
      PolicyHelpTip(
        'GDP dropped after you placed a tariff',
        'It may have raised costs for your citizens or triggered retaliation. '
            'Check "Tariffs on your colony" and consider lowering it.',
      ),
      PolicyHelpTip(
        'You are considering a tariff above 100%',
        'At that level trade with that colony all but stops. Use it only when '
            'you mean to cut them off.',
      ),
    ],
  );

  final String title;
  final IconData icon;
  final AppColorTheme colorTheme;
  final List<PolicyHelpSection> sections;
  final List<PolicyHelpTip> tips;

  const PolicyHelpTopic({
    required this.title,
    required this.icon,
    required this.colorTheme,
    required this.sections,
    required this.tips,
  });
}
