import 'package:flutter/material.dart';

class TextoAyuda extends StatelessWidget {
  const TextoAyuda(this.texto, {super.key, this.style, this.textAlign})
      : _esPista = false;

  const TextoAyuda.pista(this.texto, {super.key})
      : style = null,
        textAlign = null,
        _esPista = true;

  final String texto;
  final TextStyle? style;
  final TextAlign? textAlign;
  final bool _esPista;

  static Widget validacion(BuildContext context, String mensaje) =>
      TextoAyuda(mensaje);

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final estilo = _esPista
        ? tema.textTheme.bodyLarge
            ?.copyWith(color: tema.colorScheme.onSurfaceVariant)
        : style;
    final efectivo = DefaultTextStyle.of(context).style.merge(estilo);
    return Opacity(
      opacity: 0.9,
      child: Text.rich(
        TextSpan(
          children: [
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Padding(
                padding: const EdgeInsetsDirectional.only(end: 6),
                child: Icon(
                  Icons.error_outline,
                  size: efectivo.fontSize,
                  color: efectivo.color,
                ),
              ),
            ),
            TextSpan(text: texto),
          ],
        ),
        style: estilo,
        textAlign: textAlign,
        semanticsLabel: texto,
      ),
    );
  }
}
