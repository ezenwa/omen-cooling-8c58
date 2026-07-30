# Publicación de versiones

## Preparación

1. Actualiza las versiones en:
   - `src/plasmoid/metadata.json`;
   - `CITATION.cff`;
   - `CHANGELOG.md`;
   - ejemplos de instalación del `README.md`.
2. Ejecuta:

   ```bash
   make clean
   make dist VERSION=1.2.0
   ```

3. Verifica:

   ```bash
   cd dist
   sha256sum -c omen-cooling-8C58-installer-1.2.0.tar.zst.sha256
   ```

4. Extrae el paquete en un directorio temporal y ejecuta
   `./install.sh --check`.

## Git y GitHub

1. Guarda únicamente un estado confirmado.
2. Crea una etiqueta firmada o anotada `vX.Y.Z`.
3. Publica ambos artefactos:
   - `.tar.zst`;
   - `.tar.zst.sha256`.
4. Copia al cuerpo de la release las notas correspondientes del changelog.
5. Comprueba que GitHub Actions finalice correctamente.

No publiques `dist/` dentro de Git; los binarios pertenecen a GitHub Releases.
