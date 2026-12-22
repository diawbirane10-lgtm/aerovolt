function av_csv(file,head,T)
f = fopen(file,'w'); fprintf(f,'%s\n',head);
for i = 1:size(T,1), fprintf(f,[repmat('%.5g,',1,size(T,2)-1) '%.5g\n'],T(i,:)); end
fclose(f); fprintf('%s\n',head); fprintf([repmat('%10.4g ',1,size(T,2)) '\n'],T.');
end
