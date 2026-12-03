import 'package:flutter/material.dart';

class TextoAyuda extends StatelessWidget {
  const TextoAyuda(this.texto, {super.key, this.style, this.textAlign});

  final String texto;
  final TextStyle? style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: 0.9,
      child: Text(
        '* $texto',
        semanticsLabel: texto,
        style: style,
        textAlign: textAlign,
      ),
    );
  }
}
